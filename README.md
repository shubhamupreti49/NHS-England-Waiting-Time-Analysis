# NHS Waiting Times and Staffing by Region

Do NHS regions with more staff have shorter waits? This project compares waiting times and staffing across the seven NHS England regions in March 2025.

**Shubham Upreti · R (tidyverse, ggplot2)**

> **Correction:** an earlier version of this project said that London had the longest waits despite having the most staff. That was wrong. See [What changed](#what-changed).

## Findings

Regions with more staff relative to their waiting list had fewer long waits. The correlation is -0.79, but it rests on only seven regions and does not show that staffing caused shorter waits.

| Region | On waiting list | Over 18 weeks | Staff (FTE) per 1,000 on list |
| :-- | --: | --: | --: |
| East of England | 947,045 | 44.9% | 137 |
| Midlands | 1,391,255 | 42.7% | 187 |
| North West | 1,031,774 | 42.7% | 200 |
| South East | 1,091,910 | 40.6% | 170 |
| London | 1,178,632 | 38.9% | 205 |
| South West | 638,911 | 35.8% | 208 |
| North East and Yorkshire | 993,890 | 33.9% | 222 |

![Staff per 1,000 on the waiting list against the share waiting more than 18 weeks, by region](figures/03_staffing_and_waits.png)

Across England:

- The waiting list grew from about 4.6 million in February 2020 to 7.4 million in September 2025.
- From September 2009 to June 2025, qualified clinical staff grew by 40% and infrastructure support by 18%.

## Limitations

- **Few data points:** seven regions in one month cannot support strong conclusions.
- **Shared measure:** the staffing measure is divided by waiting list size. Long lists and long waits tend to go together, which could produce part of this pattern.
- **No controls:** the analysis does not adjust for age, deprivation, illness or type of treatment.
- **Regional averages:** they hide differences between hospitals and patients.

## Run it

```bash
Rscript 02_analysis.R
```

This recreates `figures/` and `results/`. It needs the R packages `tidyverse`, `janitor` and `ggrepel`.

| File | Contents |
| :-- | :-- |
| `01_prepare_data.R` | Builds the waiting time extract from the full NHS file (85 MB, not included) |
| `02_analysis.R` | Region mapping, calculations and figures |
| `data/rtt_incomplete_march_2025.csv` | Waiting list by local area and weeks waited, March 2025 |
| `data/NHS_Workforce_Statistics.csv` | Staff numbers by region and role |
| `data/NHS_cleaned.csv` | National waiting list over time, cleaned from `NHS_timeseries.csv` |

Data source: [NHS England statistics](https://www.england.nhs.uk/statistics/statistical-work-areas/rtt-waiting-times/).

## What changed

The first version, from December 2025, had three errors:

1. **Region mapping:** it matched only two of the seven regions, because most local areas are named after counties. The code now maps all 42 areas and stops if any are missing.
2. **Waiting time bands:** it counted people waiting 10 to 11 weeks as waiting more than 18 weeks.
3. **Double counting:** it combined people still waiting with completed and new cases, and added specialty totals to individual specialties.

It also said that staff growth was mainly administrative. The workforce data does not support that.

## AI use

Gemini helped with region mapping patterns and chart styling in the first version. Claude helped find and correct the errors above.
