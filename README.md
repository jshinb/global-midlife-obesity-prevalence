# Global Midlife Obesity Prevalence (2024)

## Overview

This repository contains R code and documentation for estimating the population-weighted prevalence of obesity among adults aged 45–64 years in 2024.

The analysis combines country-specific, age-specific obesity prevalence estimates from the NCD Risk Factor Collaboration (NCD-RisC) with population denominators from the United Nations (UN) *World Population Prospects 2024* (WPP 2024).

**The results are derived estimates produced by this repository. They are not official published global age-specific NCD-RisC estimates.**

## Main results

The analysis previously run using the specified input files produced the following estimates:

| Population | Estimated obesity prevalence |
|---|---:|
| Both sexes, ages 45–64 | 19.9% |
| Female, ages 45–64 | 23.1% |
| Male, ages 45–64 | 16.6% |

The calculation included 200 countries with matched NCD-RisC and WPP data. The corresponding population coverage was approximately 99.8% overall (approximately 99.7% for females and 99.8% for males).

These values are reported here as the results obtained in the analysis session. Re-running the script with the same source-file versions should be used to verify and regenerate them.

## Data sources

### 1. NCD Risk Factor Collaboration (NCD-RisC), adult BMI estimates

The script uses the country-specific, age-specific female and male files for adult BMI, selecting the obesity prevalence indicator (BMI ≥30 kg/m²) for 2024 and age groups 45–49, 50–54, 55–59, and 60–64.

- [NCD-RisC adult BMI data downloads](https://www.ncdrisc.org/data-downloads-adiposity.html)
- [NCD-RisC publications](https://www.ncdrisc.org/publications.html)

The NCD-RisC data-download page identifies the current adult BMI estimates as associated with the 2026 *Nature* study, “Obesity rise plateaus in developed nations and accelerates in developing nations.”

### 2. United Nations, World Population Prospects 2024

The script uses population by five-year age group and sex from the WPP 2024 **Medium variant** workbook, selecting 2024 and the four age groups 45–49 through 60–64. The WPP World aggregate is used as the denominator for population-coverage calculations.

- [World Population Prospects 2024](https://population.un.org/wpp/)
- [UN World Population Prospects Data Portal](https://population.un.org/dataportal/)
- [UN Data Portal metadata: Population by 5-year age groups and sex](https://population.un.org/dataportal/data/indicators/46/locations/566/start/1950/end/2026/metadata)

The 2024 population values in the supplied workbook are taken from the Medium variant projection series. The script reads the worksheet named `Medium variant`.

## Repository structure

```text
global-midlife-obesity-prevalence/
├── R/
│   └── estimate_global_midlife_obesity_2024.R
├── data/
│   ├── raw/
│   │   └── (place the four source files here; not committed)
│   └── README.md
├── results/
│   └── (generated CSV outputs)
├── docs/
│   └── methods.md
├── README.md
├── LICENSE
└── .gitignore
```

## Reproducing the analysis

### Required input files

Download the following four files from their official source portals and place them in `data/raw/`:

1. `NCD_RisC_Nature_2026_BMI_female_age_specific_country.zip`
2. `NCD_RisC_Nature_2026_BMI_male_age_specific_country.zip`
3. `WPP2024_POP_F02_3_POPULATION_5-YEAR_AGE_GROUPS_FEMALE.xlsx`
4. `WPP2024_POP_F02_2_POPULATION_5-YEAR_AGE_GROUPS_MALE.xlsx`

File names may change when source providers update their downloads. If so, either rename the downloaded files to the names above or update the corresponding paths in the R script.

### Run

Open the project in RStudio or set the working directory to the repository root, then run:

```r
source("R/estimate_global_midlife_obesity_2024.R")
```

The script checks for required packages and installs missing packages. Required packages are `readr`, `readxl`, `dplyr`, `tidyr`, `purrr`, and `stringr`.

### Outputs

The script writes the following files to `results/`:

- `obesity_prevalence_by_sex_and_age_2024.csv`
- `obesity_prevalence_ages_45_64_2024.csv`
- `country_level_joined_data_2024.csv`
- `unmatched_NCD_RisC_records.csv`

The country-level joined output contains derived data assembled from the source datasets. Check the terms and conditions of both source providers before redistributing that file.

## Methods and limitations

See [`docs/methods.md`](docs/methods.md) for the calculation, assumptions, and limitations.

## AI assistance

ChatGPT (OpenAI; accessed November 2026) assisted with R code development, debugging, and preparation of repository documentation. The repository maintainer is responsible for reviewing and validating the code, results, and interpretation. ChatGPT is not a data source.

## Citation

Please cite the original NCD-RisC and UN WPP 2024 sources when using the estimates. If you publish this repository, add its GitHub URL, version, and access date to your citation.
