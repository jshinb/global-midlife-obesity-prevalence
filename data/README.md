# Input data

This folder is intended to hold the original source files needed to run the analysis.

## Obtain the NCD-RisC files

Visit the [NCD-RisC adult BMI data-download page](https://www.ncdrisc.org/data-downloads-adiposity.html) and download the country-specific age-specific files for females and males. The script expects:

- `NCD_RisC_Nature_2026_BMI_female_age_specific_country.zip`
- `NCD_RisC_Nature_2026_BMI_male_age_specific_country.zip`

The files should contain country-level adult BMI estimates by age group. The script selects the 2024 obesity prevalence indicator (BMI ≥30 kg/m²).

## Obtain the UN WPP 2024 files

Visit [World Population Prospects 2024](https://population.un.org/wpp/) and download the population-by-five-year-age-group-and-sex Excel files for females and males. The script expects:

- `WPP2024_POP_F02_3_POPULATION_5-YEAR_AGE_GROUPS_FEMALE.xlsx`
- `WPP2024_POP_F02_2_POPULATION_5-YEAR_AGE_GROUPS_MALE.xlsx`

The script reads the `Medium variant` worksheet and selects 2024, the four age groups 45–49 through 60–64, country/area rows, and the World aggregate (location code 900).

## Data handling

Place all four files in this `raw/` directory. The raw files are excluded from Git by the repository `.gitignore` file. This avoids redistributing third-party source data without checking the applicable terms.

Record the actual download date, exact file names, and any source-version information in your project notes. If the provider changes a file name or workbook layout, update the R script and this document accordingly.
