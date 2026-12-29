# Builds data/rtt_incomplete_march_2025.csv from the full NHS England file.
# You only need this to rebuild the extract. The full file (85 MB) is not in the repository.
#
# Usage: Rscript 01_prepare_data.R path/to/RTT_NHS_March.csv

suppressPackageStartupMessages({
  library(tidyverse)
  library(janitor)
})

raw_path <- commandArgs(trailingOnly = TRUE)[1]
if (is.na(raw_path)) stop("Give the path to the full RTT file.")

read_csv(raw_path, show_col_types = FALSE) |>
  clean_names() |>
  # Part_2 is the waiting list: people still waiting at the end of the month.
  # The other parts are completed or new pathways, so adding them double-counts.
  # C_999 is the total across specialties, so specialties are not added to it.
  filter(rtt_part_type == "Part_2", treatment_function_code == "C_999") |>
  select(icb = commissioner_parent_name, starts_with("gt_")) |>
  pivot_longer(-icb, names_to = "band", values_to = "patients") |>
  mutate(weeks_from = as.integer(str_match(band, "^gt_(\\d+)")[, 2])) |>
  group_by(icb, weeks_from) |>
  summarise(patients = sum(patients, na.rm = TRUE), .groups = "drop") |>
  write_csv("data/rtt_incomplete_march_2025.csv")
