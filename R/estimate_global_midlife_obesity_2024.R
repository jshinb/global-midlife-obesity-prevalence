# Global obesity prevalence among adults aged 45-64, 2024
# Sources:
#   - NCD-RisC 2026 age-specific country estimates (female and male ZIP files)
#   - UN World Population Prospects 2024, population by five-year age group and sex
#
# The script calculates population-weighted prevalence from country-level estimates.
# The WPP 2024 "Medium variant" sheet is used for 2024 population counts.
# WPP population values are in thousands; this unit cancels in the weighted mean.

# ----------------------------- Packages ---------------------------------------
required_packages <- c("readr", "readxl", "dplyr", "tidyr", "purrr", "stringr")

missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]
if (length(missing_packages) > 0) {
  install.packages(missing_packages)
}

suppressPackageStartupMessages({
  library(readr)
  library(readxl)
  library(dplyr)
  library(tidyr)
  library(purrr)
  library(stringr)
})

# ----------------------------- File paths -------------------------------------
# Run this script with the repository root as the working directory.
# Place the four original input files in data/raw/.
input_dir <- file.path("data", "raw")

female_ncd_zip <- file.path(
  input_dir, "NCD_RisC_Nature_2026_BMI_female_age_specific_country.zip"
)
male_ncd_zip <- file.path(
  input_dir, "NCD_RisC_Nature_2026_BMI_male_age_specific_country.zip"
)
female_wpp_xlsx <- file.path(
  input_dir, "WPP2024_POP_F02_3_POPULATION_5-YEAR_AGE_GROUPS_FEMALE.xlsx"
)
male_wpp_xlsx <- file.path(
  input_dir, "WPP2024_POP_F02_2_POPULATION_5-YEAR_AGE_GROUPS_MALE.xlsx"
)

input_files <- c(
  female_ncd_zip, male_ncd_zip, female_wpp_xlsx, male_wpp_xlsx
)
if (!all(file.exists(input_files))) {
  stop(
    "Could not find these input file(s):\n",
    paste(input_files[!file.exists(input_files)], collapse = "\n"),
    "\nPut all four files in input_dir or edit the paths in the script."
  )
}

output_dir <- file.path("results")
dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)

# ----------------------------- Settings ---------------------------------------
target_year <- 2024L
age_groups <- c("45-49", "50-54", "55-59", "60-64")

obesity_column <- "Prevalence of BMI>=30 kg/m² (obesity)"

# ----------------------------- Read NCD-RisC ----------------------------------
read_ncd_zip <- function(zip_path, sex_label) {
  zip_contents <- unzip(zip_path, list = TRUE)$Name
  csv_member <- zip_contents[
    str_detect(zip_contents, regex("\\.csv$", ignore_case = TRUE))
  ]

  if (length(csv_member) != 1L) {
    stop("Expected exactly one CSV file in: ", zip_path)
  }

  readr::read_csv(
    unz(zip_path, csv_member),
    show_col_types = FALSE,
    progress = FALSE
  ) %>%
    mutate(
      Year = as.integer(Year),
      ISO = toupper(trimws(as.character(ISO))),
      `Age group` = trimws(as.character(`Age group`))
    ) %>%
    filter(
      Year == target_year,
      `Age group` %in% age_groups
    ) %>%
    transmute(
      ISO = ISO,
      age_group = `Age group`,
      Sex = sex_label,
      obesity_prevalence = .data[[obesity_column]]
    )
}

ncd_female <- read_ncd_zip(female_ncd_zip, "Female")
ncd_male   <- read_ncd_zip(male_ncd_zip, "Male")
ncd_data   <- bind_rows(ncd_female, ncd_male)

# Check that the NCD-RisC input has one observation per country, sex and age band.
duplicate_ncd <- ncd_data %>%
  count(ISO, Sex, age_group) %>%
  filter(n != 1L)

if (nrow(duplicate_ncd) > 0L) {
  stop("Duplicate or unexpected NCD-RisC country/sex/age records were found.")
}

if (anyNA(ncd_data$obesity_prevalence)) {
  stop("Missing obesity prevalence values found in the selected NCD-RisC records.")
}

# NCD-RisC prevalence values are proportions (e.g., 0.20 = 20%), not percentages.
if (any(ncd_data$obesity_prevalence < 0 |
        ncd_data$obesity_prevalence > 1, na.rm = TRUE)) {
  stop("Obesity prevalence values are not all between 0 and 1.")
}

# ----------------------------- Read UN population data ------------------------
read_wpp_sex <- function(xlsx_path, sex_label) {
  # The column header is on Excel row 17 in the supplied WPP workbook.
  wpp <- readxl::read_excel(
    xlsx_path,
    sheet = "Medium variant",
    skip = 16,
    col_types = "text",
    .name_repair = "unique"
  )
  
  required_columns <- c(
    "Variant", "Region, subregion, country or area *",
    "Location code", "ISO3 Alpha-code", "Type", "Year",
    age_groups
  )
  
  missing_columns <- setdiff(required_columns, names(wpp))
  if (length(missing_columns) > 0L) {
    stop(
      "Expected WPP columns were not found in ", xlsx_path, ":\n",
      paste(missing_columns, collapse = ", ")
    )
  }
  
  # Country/Area rows are used for matching to NCD-RisC ISO3 codes.
  country_population <- wpp %>%
    mutate(
      Variant = trimws(as.character(Variant)),
      Type = trimws(as.character(Type)),
      Year = as.integer(Year),
      ISO = toupper(trimws(as.character(`ISO3 Alpha-code`)))
    ) %>%
    filter(
      Variant == "Medium",
      Year == target_year,
      Type == "Country/Area",
      !is.na(ISO),
      ISO != ""
    ) %>%
    select(ISO, all_of(age_groups)) %>%
    pivot_longer(
      cols = all_of(age_groups),
      names_to = "age_group",
      values_to = "population_thousands"
    ) %>%
    mutate(
      ISO = as.character(ISO),
      age_group = as.character(age_group),
      Sex = sex_label,
      # Excel may import population cells as character (e.g. if formatted
      # with separators or mixed cell types). Convert explicitly to numeric.
      population_thousands = readr::parse_number(
        as.character(population_thousands)
      )
    )
  
  # The World aggregate is retained separately to calculate population coverage.
  world_population <- wpp %>%
    mutate(
      Variant = trimws(as.character(Variant)),
      Year = as.integer(Year),
      `Location code` = as.integer(`Location code`)
    ) %>%
    filter(
      Variant == "Medium",
      Year == target_year,
      `Location code` == 900
    ) %>%
    select(all_of(age_groups)) %>%
    pivot_longer(
      cols = all_of(age_groups),
      names_to = "age_group",
      values_to = "world_population_thousands"
    ) %>%
    mutate(
      age_group = as.character(age_group),
      Sex = sex_label,
      world_population_thousands = readr::parse_number(
        as.character(world_population_thousands)
      )
    )
  
  if (nrow(country_population) == 0L || nrow(world_population) != length(age_groups)) {
    stop("Could not identify the 2024 WPP country or World population rows in: ", xlsx_path)
  }
  
  list(
    country = country_population,
    world = world_population
  )
}

wpp_female <- read_wpp_sex(female_wpp_xlsx, "Female")
wpp_male   <- read_wpp_sex(male_wpp_xlsx, "Male")

wpp_country <- bind_rows(wpp_female$country, wpp_male$country)
wpp_world   <- bind_rows(wpp_female$world, wpp_male$world)

# Check that WPP has one population record per country, sex and age band.
duplicate_wpp <- wpp_country %>%
  count(ISO, Sex, age_group) %>%
  filter(n != 1L)

if (nrow(duplicate_wpp) > 0L) {
  stop("Duplicate or unexpected WPP country/sex/age records were found.")
}

# Normalize join keys defensively before matching.
ncd_data <- ncd_data %>%
  mutate(
    ISO = toupper(trimws(as.character(ISO))),
    Sex = trimws(as.character(Sex)),
    age_group = trimws(as.character(age_group))
  )

wpp_country <- wpp_country %>%
  mutate(
    ISO = toupper(trimws(as.character(ISO))),
    Sex = trimws(as.character(Sex)),
    age_group = trimws(as.character(age_group))
  )

if (anyNA(wpp_country$population_thousands) ||
    anyNA(wpp_world$world_population_thousands)) {
  stop(
    "Some WPP population values could not be converted to numeric. ",
    "Check the selected worksheet and age-group columns."
  )
}

# ----------------------------- Join and audit ---------------------------------
# Show key-level diagnostics if the join does not match as expected.
cat("\\nNCD-RisC records: ", nrow(ncd_data), "\\n", sep = "")
cat("WPP country-age-sex records: ", nrow(wpp_country), "\\n", sep = "")
cat("Common ISO codes: ",
    length(intersect(unique(ncd_data$ISO), unique(wpp_country$ISO))),
    "\\n", sep = "")
cat("NCD-RisC sex labels: ", paste(sort(unique(ncd_data$Sex)), collapse = ", "), "\\n", sep = "")
cat("WPP sex labels: ", paste(sort(unique(wpp_country$Sex)), collapse = ", "), "\\n", sep = "")

joined <- ncd_data %>%
  inner_join(
    wpp_country,
    by = c("ISO", "Sex", "age_group")
  )

# Report any NCD-RisC records without a matching WPP population record.
unmatched_ncd <- anti_join(
  ncd_data,
  wpp_country,
  by = c("ISO", "Sex", "age_group")
)

if (nrow(joined) == 0L) {
  stop("No NCD-RisC records matched the WPP population data.")
}

# Check that all selected country-level estimates have positive population weights.
if (anyNA(joined$population_thousands) ||
    any(joined$population_thousands <= 0)) {
  stop("Missing or non-positive WPP population weights found.")
}

# ----------------------------- Weighted estimates -----------------------------
# Weighted prevalence = sum(country prevalence * country population) /
#                       sum(country population).
#
# Population is used as the weight for each country within each sex and age band.
weighted_result <- function(data, group_columns) {
  data %>%
    group_by(across(all_of(group_columns))) %>%
    summarise(
      countries_with_data = n_distinct(ISO),
      population_covered_thousands = sum(population_thousands),
      obesity_burden_weighted = sum(
        obesity_prevalence * population_thousands
      ),
      prevalence = obesity_burden_weighted / population_covered_thousands,
      .groups = "drop"
    )
}

# Sex-specific estimates for each five-year age group.
age_by_sex <- weighted_result(joined, c("Sex", "age_group"))

# Combined-sex estimates for each five-year age group.
age_both_sexes <- weighted_result(
  joined %>% mutate(Sex = "Both sexes"),
  c("Sex", "age_group")
)

# Sex-specific estimates pooled across all four age groups (ages 45-64).
age_45_64_by_sex <- weighted_result(joined, "Sex") %>%
  mutate(age_group = "45-64")

# Combined-sex estimate pooled across all four age groups (ages 45-64).
age_45_64_both <- weighted_result(
  joined %>% mutate(Sex = "Both sexes"),
  "Sex"
) %>%
  mutate(age_group = "45-64")

# Add World population totals and calculate the proportion of the global
# population represented by the countries with NCD-RisC estimates.
world_both_sexes <- wpp_world %>%
  group_by(age_group) %>%
  summarise(
    world_population_thousands = sum(world_population_thousands),
    .groups = "drop"
  ) %>%
  mutate(Sex = "Both sexes")

world_for_coverage <- bind_rows(
  wpp_world,
  world_both_sexes
)

add_coverage <- function(result) {
  result %>%
    left_join(world_for_coverage, by = c("Sex", "age_group")) %>%
    mutate(
      population_coverage = population_covered_thousands /
        world_population_thousands
    )
}

age_by_sex <- add_coverage(age_by_sex)
age_both_sexes <- add_coverage(age_both_sexes)
age_45_64_by_sex <- add_coverage(age_45_64_by_sex)

# For the pooled 45-64 result, sum the World population across the four age bands.
world_45_64 <- world_for_coverage %>%
  filter(age_group %in% age_groups) %>%
  group_by(Sex) %>%
  summarise(
    world_population_thousands = sum(world_population_thousands),
    .groups = "drop"
  ) %>%
  mutate(age_group = "45-64")

# Apply the pooled 45-64 World population denominator to both the
# sex-specific estimates and the combined-sex estimate.
world_45_64_by_sex <- world_45_64 %>%
  filter(Sex %in% c("Female", "Male"))

age_45_64_by_sex <- age_45_64_by_sex %>%
  select(-world_population_thousands, -population_coverage) %>%
  left_join(world_45_64_by_sex, by = c("Sex", "age_group")) %>%
  mutate(
    population_coverage =
      population_covered_thousands / world_population_thousands
  )
age_45_64_by_sex %>%
  select(Sex, prevalence, population_covered_thousands,
         world_population_thousands, population_coverage)

age_45_64_both <- age_45_64_both %>%
  left_join(
    world_45_64 %>% filter(Sex == "Both sexes"),
    by = c("Sex", "age_group")
  ) %>%
  mutate(
    population_coverage = population_covered_thousands /
      world_population_thousands
  )

# Validate the pooled 45-64 population coverage calculations.
age_45_64_results_check <- bind_rows(age_45_64_by_sex, age_45_64_both)

if (anyNA(age_45_64_results_check$population_coverage) ||
    any(age_45_64_results_check$population_coverage <= 0 |
        age_45_64_results_check$population_coverage > 1)) {
  stop("Pooled 45-64 population coverage is missing or outside (0, 1].")
}

# Final tables.
age_specific_results <- bind_rows(age_by_sex, age_both_sexes) %>%
  arrange(factor(Sex, levels = c("Female", "Male", "Both sexes")),
          factor(age_group, levels = c(age_groups, "45-64")))

age_45_64_results <- bind_rows(age_45_64_by_sex, age_45_64_both) %>%
  arrange(factor(Sex, levels = c("Female", "Male", "Both sexes")))

# ----------------------------- Save outputs -----------------------------------
readr::write_csv(
  age_specific_results,
  file.path(output_dir, "obesity_prevalence_by_sex_and_age_2024.csv")
)

readr::write_csv(
  age_45_64_results,
  file.path(output_dir, "obesity_prevalence_ages_45_64_2024.csv")
)

readr::write_csv(
  joined,
  file.path(output_dir, "country_level_joined_data_2024.csv")
)

readr::write_csv(
  unmatched_ncd,
  file.path(output_dir, "unmatched_NCD_RisC_records.csv")
)

# ----------------------------- Print key results ------------------------------
format_percent <- function(x) sprintf("%.2f%%", 100 * x)

cat("\nPopulation-weighted global obesity prevalence, ages 45-64, 2024\n")
cat("---------------------------------------------------------------\n")

print(
  age_45_64_results %>%
    transmute(
      Sex,
      prevalence = format_percent(prevalence),
      population_coverage = format_percent(population_coverage),
      countries_with_data
    )
)

cat("\nPopulation-weighted prevalence by five-year age group\n")
print(
  age_specific_results %>%
    filter(age_group %in% age_groups) %>%
    transmute(
      Sex,
      age_group,
      prevalence = format_percent(prevalence),
      population_coverage = format_percent(population_coverage)
    )
)

cat("\nNumber of unmatched NCD-RisC records: ", nrow(unmatched_ncd), "\n", sep = "")
cat("Output files saved in: ", normalizePath(output_dir), "\n", sep = "")

# ----------------------------- Interpretation notes --------------------------
# 1. The estimates are population-weighted aggregations of country-level
#    NCD-RisC prevalence estimates, not official NCD-RisC global age-specific
#    estimates.
# 2. The 2024 population counts are taken from the WPP 2024 "Medium variant"
#    worksheet. The WPP "Estimates" worksheet ends in 2023; 2024 is in the
#    Medium variant projection series.
# 3. Population coverage is calculated against the WPP World aggregate.
# 4. The NCD-RisC country-level lower and upper uncertainty limits are not
#    combined here. A weighted average of country-specific interval endpoints
#    would not constitute a valid global 95% uncertainty interval.
# 5. The weighted estimate is calculated over countries with matching NCD-RisC
#    and WPP records. Population coverage is reported so this can be assessed.
