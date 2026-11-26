# Methods

## Objective

Estimate global obesity prevalence among adults aged 45–64 years in 2024, separately for females and males and for both sexes combined.

## Data sources

Country-specific, age-specific obesity prevalence estimates are taken from the NCD Risk Factor Collaboration (NCD-RisC) adult BMI country datasets. Population denominators are taken from the United Nations *World Population Prospects 2024* (WPP 2024), population by five-year age group and sex, Medium variant.

The script uses the following age groups: 45–49, 50–54, 55–59, and 60–64 years. Obesity is defined as BMI ≥30 kg/m².

## Data preparation

The female and male NCD-RisC ZIP files are read separately and combined. Records are restricted to 2024 and the four specified age groups. The obesity prevalence variable is retained as a proportion (for example, 0.20 represents 20%).

The female and male WPP workbooks are read from the `Medium variant` worksheet. The script selects 2024 country/area records with ISO3 codes, reshapes the five-year age-group population columns to long format, and reads the World aggregate (location code 900) separately for coverage calculations. WPP population values are expressed in thousands; this unit cancels in the weighted prevalence calculation.

The datasets are matched by ISO3 country code, sex, and five-year age group. Countries without a matching record in both sources do not contribute to the weighted estimate. The script exports unmatched NCD-RisC records for audit.

## Population-weighted prevalence

For country c, sex s, and age group a, let:

- P(c,s,a) be the NCD-RisC obesity prevalence expressed as a proportion;
- N(c,s,a) be the corresponding WPP population.

The pooled prevalence is calculated as:

Pooled prevalence = sum[P(c,s,a) × N(c,s,a)] / sum[N(c,s,a)]

For female and male estimates, the calculation is performed separately using the corresponding sex-specific populations. For the combined-sex estimate, female and male country-age records are pooled and weighted by their corresponding sex-specific populations.

The ages 45–64 estimate pools the four five-year age groups using their population denominators. It is not the unweighted arithmetic mean of the four age-specific prevalence estimates, nor the unweighted mean of country estimates.

## Population coverage

Population coverage is calculated as:

Population coverage = population in countries with matched prevalence data / WPP World population for the same sex and age group.

For the pooled ages 45–64 estimate, the World denominator is the sum of the four relevant five-year World age-group populations. The combined-sex denominator is obtained by summing the female and male World populations.

## Reported estimates

The analysis previously run with the specified input files produced:

- Both sexes: 19.9%
- Female: 23.1%
- Male: 16.6%

The reported analysis included 200 countries with matched data and approximately 99.8% population coverage overall. These are derived population-weighted aggregations of country-level estimates and should not be described as official NCD-RisC global estimates.

## Uncertainty

The script does not calculate a global confidence or uncertainty interval. It does not combine country-specific lower and upper uncertainty limits. A population-weighted average of lower limits and upper limits would not, by itself, provide a valid global 95% uncertainty interval. A defensible global interval would require an appropriate uncertainty-propagation method and access to suitable uncertainty draws or equivalent information from the source model.

## Limitations

1. The estimates depend on the country-level NCD-RisC estimates and their underlying modelling assumptions.
2. Only countries with records that can be matched between NCD-RisC and WPP by ISO3 code, sex, and age group contribute to the weighted estimate.
3. The WPP 2024 Medium variant provides the population denominators used here; alternative population variants would produce different denominators.
4. The resulting global estimate is a researcher-derived aggregation, not an official published NCD-RisC global age-specific estimate.
5. The script does not propagate uncertainty from the country-specific prevalence estimates into a global uncertainty interval.
