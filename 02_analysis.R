# NHS England waiting times and staffing by region, March 2025.
# Run from the repository folder: Rscript 02_analysis.R

suppressPackageStartupMessages({
  library(tidyverse)
  library(janitor)
  library(ggrepel)
})

snapshot <- as.Date("2025-03-31")
blue <- "#2a78d6"
grey <- "#a8a7a1"
ink <- "#52514e"

theme_set(
  theme_minimal(base_size = 13) +
    theme(
      panel.grid.minor = element_blank(),
      plot.title = element_text(face = "bold"),
      plot.title.position = "plot",
      plot.caption.position = "plot",
      plot.caption = element_text(hjust = 0, colour = ink),
      plot.background = element_rect(fill = "white", colour = NA)
    )
)

save_plot <- function(name, plot, height = 5) {
  ggsave(file.path("figures", name), plot, width = 8, height = height, dpi = 150)
}

# 1. Map each Integrated Care Board (ICB) to its NHS region -------------------
# Most ICBs are named after counties, so each one is matched by place name.

icb_region <- function(x) {
  case_when(
    str_detect(x, "LONDON") ~ "London",
    str_detect(x, "BEDFORDSHIRE|CAMBRIDGESHIRE|HERTFORDSHIRE|MID AND SOUTH ESSEX|NORFOLK|SUFFOLK") ~ "East of England",
    str_detect(x, "BIRMINGHAM|BLACK COUNTRY|COVENTRY|DERBY|HEREFORDSHIRE|LEICESTER|LINCOLNSHIRE|NORTHAMPTONSHIRE|NOTTINGHAM|SHROPSHIRE|STAFFORDSHIRE") ~ "Midlands",
    str_detect(x, "CHESHIRE|MANCHESTER|LANCASHIRE") ~ "North West",
    str_detect(x, "BUCKINGHAMSHIRE|FRIMLEY|HAMPSHIRE|KENT|SURREY|SUSSEX") ~ "South East",
    str_detect(x, "BATH|BRISTOL|CORNWALL|DEVON|DORSET|GLOUCESTERSHIRE|SOMERSET") ~ "South West",
    str_detect(x, "HUMBER|NORTH EAST AND NORTH CUMBRIA|SOUTH YORKSHIRE|WEST YORKSHIRE") ~ "North East and Yorkshire"
  )
}

waits <- read_csv("data/rtt_incomplete_march_2025.csv", show_col_types = FALSE) |>
  mutate(region = icb_region(icb))

# Stop if the mapping is incomplete: there are 42 ICBs in seven regions.
mapped <- waits |> filter(!is.na(region)) |> distinct(icb, region)
unmapped <- waits |> filter(is.na(region), !is.na(icb)) |> distinct(icb)
stopifnot(nrow(mapped) == 42, n_distinct(mapped$region) == 7, nrow(unmapped) == 0)

# 2. Waiting times and staffing by region ------------------------------------

workforce <- read_csv("data/NHS_Workforce_Statistics.csv", show_col_types = FALSE) |>
  clean_names() |>
  mutate(date = as.Date(date)) |>
  filter(data_type == "FTE")

staff <- workforce |>
  filter(date == snapshot, staff_group == "Total") |>
  select(region = nhse_region_name, staff_fte = total)

regions <- waits |>
  filter(!is.na(region)) |>
  group_by(region) |>
  summarise(
    waiting = sum(patients),
    over_18_weeks_pct = 100 * sum(patients[weeks_from >= 18]) / sum(patients)
  ) |>
  inner_join(staff, by = "region") |>
  mutate(staff_per_1000_waiting = 1000 * staff_fte / waiting) |>
  arrange(desc(over_18_weeks_pct))
stopifnot(nrow(regions) == 7)

england_pct <- waits |>
  summarise(p = 100 * sum(patients[weeks_from >= 18]) / sum(patients)) |>
  pull(p)

# 3. Staff growth in England -------------------------------------------------

groups <- c(
  "Professionally qualified clinical staff" = "Qualified clinical staff",
  "Support to clinical staff" = "Support to clinical staff",
  "NHS infrastructure support" = "Infrastructure support"
)
growth <- workforce |>
  filter(nhse_region_name == "England", staff_group %in% names(groups)) |>
  group_by(group = groups[staff_group]) |>
  arrange(date, .by_group = TRUE) |>
  summarise(
    from = first(date), to = last(date),
    fte_from = first(total), fte_to = last(total)
  ) |>
  mutate(
    growth_pct = 100 * (fte_to / fte_from - 1),
    share_of_growth_pct = 100 * (fte_to - fte_from) / sum(fte_to - fte_from)
  ) |>
  arrange(desc(growth_pct))

write_csv(mutate(regions, across(where(is.numeric), \(x) round(x, 1))), "results/regions.csv")
write_csv(mutate(growth, across(where(is.numeric), \(x) round(x, 1))), "results/staff_growth.csv")

# 4. Figures -----------------------------------------------------------------

list_size <- read_csv("data/NHS_cleaned.csv", show_col_types = FALSE) |>
  transmute(date = as.Date(date), millions = as.numeric(total_waiting_mil)) |>
  filter(!is.na(millions))

save_plot("01_waiting_list.png",
  ggplot(list_size, aes(date, millions)) +
    geom_vline(xintercept = as.Date("2020-03-01"), linetype = "dashed", colour = grey) +
    annotate("text", as.Date("2020-02-01"), 7.6, label = "COVID-19", hjust = 1.1, colour = ink) +
    geom_line(colour = blue, linewidth = 1) +
    scale_y_continuous(limits = c(0, 8), labels = \(x) paste0(x, "M")) +
    labs(title = "The NHS waiting list grew sharply after 2020", x = NULL, y = "Waiting list (pathways)",
         caption = "Source: NHS England referral to treatment data, including estimates for missing data."))

save_plot("02_waits_by_region.png",
  ggplot(regions, aes(over_18_weeks_pct, fct_reorder(region, over_18_weeks_pct), fill = region == "London")) +
    geom_col(width = 0.65) +
    geom_text(aes(label = sprintf("%.1f%%", over_18_weeks_pct)), hjust = -0.15, colour = ink) +
    scale_fill_manual(values = c(`TRUE` = blue, `FALSE` = grey), guide = "none") +
    scale_x_continuous(limits = c(0, 50), labels = \(x) paste0(x, "%")) +
    labs(title = "London ranks fifth of seven regions for long waits", x = "Waiting more than 18 weeks, March 2025", y = NULL,
         caption = "Source: NHS England referral to treatment data, incomplete pathways.") +
    theme(panel.grid.major.y = element_blank()))

save_plot("03_staffing_and_waits.png",
  ggplot(regions, aes(staff_per_1000_waiting, over_18_weeks_pct)) +
    geom_point(aes(colour = region == "London"), size = 4) +
    geom_text_repel(aes(label = region), colour = ink, seed = 1, point.padding = 6, min.segment.length = 1) +
    scale_colour_manual(values = c(`TRUE` = blue, `FALSE` = grey), guide = "none") +
    scale_y_continuous(labels = \(x) paste0(x, "%")) +
    labs(title = "Regions with more staff for their waiting list had fewer long waits",
         x = "Staff (FTE) per 1,000 on the waiting list", y = "Waiting more than 18 weeks",
         caption = "Seven regions, March 2025. An association, not evidence of cause.\nSource: NHS England referral to treatment and workforce data."))

save_plot("04_staff_growth.png",
  ggplot(growth, aes(growth_pct, fct_reorder(group, growth_pct))) +
    geom_col(width = 0.6, fill = blue) +
    geom_text(aes(label = sprintf("+%.0f%%", growth_pct)), hjust = -0.2, colour = ink) +
    scale_x_continuous(limits = c(0, 52), labels = \(x) paste0(x, "%")) +
    labs(title = "Clinical staff grew faster than infrastructure staff",
         x = "Growth in full-time equivalent staff, September 2009 to June 2025", y = NULL,
         caption = "Source: NHS workforce statistics, England.") +
    theme(panel.grid.major.y = element_blank()), height = 4)

# 5. Print the headline results ----------------------------------------------

print(regions)
print(growth)
cat(sprintf("England, waiting more than 18 weeks: %.1f%%\n", england_pct))
cat(sprintf("Correlation, staffing and long waits: %.2f (Spearman %.2f, 7 regions)\n",
            cor(regions$staff_per_1000_waiting, regions$over_18_weeks_pct),
            cor(regions$staff_per_1000_waiting, regions$over_18_weeks_pct, method = "spearman")))
no_london <- filter(regions, region != "London")
cat(sprintf("Correlation without London: %.2f\n",
            cor(no_london$staff_per_1000_waiting, no_london$over_18_weeks_pct)))
