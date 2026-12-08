
# The initial code

#library(httr)   Don't need after running the first time
#library(jsonlite)
#library(dplyr)

# Read the key from .Renviron
api_key <- Sys.getenv("APISPORTS_KEY")
if (api_key == "") {
  stop("API key not found. Add APISPORTS_KEY=your_key to .Renviron and restart R.")
}

base_url <- "https://v1.american-football.api-sports.io"

# ---- 2. Function to pull one season of NFL games ----
get_games <- function(season, league = 1) {
  res <- GET(
    url = paste0(base_url, "/games"),
    add_headers(`x-apisports-key` = api_key),
    query = list(league = league, season = season)
  )
  
  stop_for_status(res)
  parsed <- fromJSON(content(res, as = "text", encoding = "UTF-8"),
                     simplifyVector = FALSE)
  
  # The API reports problems here (bad key, rate limit, etc.)
  if (length(parsed$errors) > 0) {
    print(parsed$errors)
    stop("API returned an error. See message above.")
  }
  
  parsed$response
}

# ---- 3. Pull the 2024 season and inspect one raw game ----
games_raw <- get_games(season = 2024)
length(games_raw)                    # number of games returned
if (length(games_raw) == 0) stop("No games returned. Check your plan's season coverage.")
str(games_raw[[1]], max.level = 3)   # confirm field names match the code below

# ---- 4. Flatten into a clean table ----
# Helper so missing/NULL fields become NA instead of causing errors
val <- function(x) if (is.null(x)) NA else x

games_df <- bind_rows(lapply(games_raw, function(g) {
  home_score <- val(g$scores$home$total)
  away_score <- val(g$scores$away$total)
  
  winner <- if (is.na(home_score) || is.na(away_score)) {
    NA_character_            # game not played / no score yet
  } else if (home_score > away_score) {
    g$teams$home$name
  } else if (away_score > home_score) {
    g$teams$away$name
  } else {
    "Tie"
  }
  
  data.frame(
    game_id    = val(g$game$id),
    season     = val(g$league$season),
    stage      = val(g$game$stage),
    week       = val(g$game$week),
    date       = val(g$game$date$date),
    home_team  = val(g$teams$home$name),
    away_team  = val(g$teams$away$name),
    home_score = home_score,
    away_score = away_score,
    winner     = winner,
    venue      = val(g$game$venue$name),
    venue_city = val(g$game$venue$city),
    stringsAsFactors = FALSE
  )
}))

# ---- 5. Look at the result and save it ----
head(games_df)
write.csv(games_df, "nfl_games_2024.csv", row.names = FALSE)


# Checking to see if we are getting all of the games in the season

nrow(games_df)                 # total rows
table(games_df$stage)          # games per stage (regular season, playoffs, etc.)
table(games_df$week)           # regular season should be about 16 games per week (14 to 16 during bye weeks)
sum(is.na(games_df$venue))     # games missing a venue
sum(is.na(games_df$venue_city))# games missing a city

# The exact columns that we need 

matchups <- games_df %>%
  filter(stage == "Regular Season") %>%
  select(date, week, home_team, away_team, winner, venue, venue_city)

nrow(matchups)        # should be 272
head(matchups, 20)
View(matchups)

write.csv(matchups, "nfl_2024_regular_season_matchups.csv", row.names = FALSE)

# Trying to save the csv 

getwd()                  # shows the folder the CSV was saved in
list.files(pattern = "nfl")   # confirms the file names

# Code for the 2023 regular season games

library(httr)
library(jsonlite)
library(dplyr)

# Read the key from .Renviron
api_key <- Sys.getenv("APISPORTS_KEY")
if (api_key == "") {
  stop("API key not found. Add APISPORTS_KEY=your_key to .Renviron and restart R.")
}

base_url <- "https://v1.american-football.api-sports.io"

# ---- 2. Function to pull one season of NFL games ----
get_games <- function(season, league = 1) {
  res <- GET(
    url = paste0(base_url, "/games"),
    add_headers(`x-apisports-key` = api_key),
    query = list(league = league, season = season)
  )
  
  stop_for_status(res)
  parsed <- fromJSON(content(res, as = "text", encoding = "UTF-8"),
                     simplifyVector = FALSE)
  
  if (length(parsed$errors) > 0) {
    print(parsed$errors)
    stop("API returned an error. See message above.")
  }
  
  parsed$response
}

# ---- 3. Pull the 2023 season ----
games_raw_2023 <- get_games(season = 2023)
length(games_raw_2023)
if (length(games_raw_2023) == 0) stop("No games returned. Check your plan's season coverage.")

# ---- 4. Flatten into a clean table ----
val <- function(x) if (is.null(x)) NA else x

games_df_2023 <- bind_rows(lapply(games_raw_2023, function(g) {
  home_score <- val(g$scores$home$total)
  away_score <- val(g$scores$away$total)
  
  winner <- if (is.na(home_score) || is.na(away_score)) {
    NA_character_
  } else if (home_score > away_score) {
    g$teams$home$name
  } else if (away_score > home_score) {
    g$teams$away$name
  } else {
    "Tie"
  }
  
  data.frame(
    game_id    = val(g$game$id),
    season     = val(g$league$season),
    stage      = val(g$game$stage),
    week       = val(g$game$week),
    date       = val(g$game$date$date),
    home_team  = val(g$teams$home$name),
    away_team  = val(g$teams$away$name),
    home_score = home_score,
    away_score = away_score,
    winner     = winner,
    venue      = val(g$game$venue$name),
    venue_city = val(g$game$venue$city),
    stringsAsFactors = FALSE
  )
}))

# ---- 5. Save the full pull (all stages) ----
write.csv(games_df_2023, "nfl_games_2023.csv", row.names = FALSE)

# ---- 6. Regular season matchups only ----
matchups_2023 <- games_df_2023 %>%
  filter(stage == "Regular Season") %>%
  select(date, week, home_team, away_team, winner, venue, venue_city)

write.csv(matchups_2023, "nfl_2023_regular_season_matchups.csv", row.names = FALSE)

# ---- 7. Checks ----
nrow(games_df_2023)                    # total rows (all stages)
table(games_df_2023$stage)             # games per stage
nrow(matchups_2023)                    # regular season, should be 272
sum(is.na(games_df_2023$venue))        # missing venues
sum(is.na(games_df_2023$venue_city))   # missing cities
sum(duplicated(games_df_2023$game_id)) # should be 0

head(matchups_2023, 20)
View(matchups_2023)

# Now to do the 2022 season


library(httr)
library(jsonlite)
library(dplyr)

# Read the key from .Renviron
api_key <- Sys.getenv("APISPORTS_KEY")
if (api_key == "") {
  stop("API key not found. Add APISPORTS_KEY=your_key to .Renviron and restart R.")
}

base_url <- "https://v1.american-football.api-sports.io"

# ---- 2. Function to pull one season of NFL games ----
get_games <- function(season, league = 1) {
  res <- GET(
    url = paste0(base_url, "/games"),
    add_headers(`x-apisports-key` = api_key),
    query = list(league = league, season = season)
  )
  
  stop_for_status(res)
  parsed <- fromJSON(content(res, as = "text", encoding = "UTF-8"),
                     simplifyVector = FALSE)
  
  if (length(parsed$errors) > 0) {
    print(parsed$errors)
    stop("API returned an error. See message above.")
  }
  
  parsed$response
}

# ---- 3. Pull the 2022 season ----
games_raw_2022 <- get_games(season = 2022)
length(games_raw_2022)
if (length(games_raw_2022) == 0) stop("No games returned. Check your plan's season coverage.")

# ---- 4. Flatten into a clean table ----
val <- function(x) if (is.null(x)) NA else x

games_df_2022 <- bind_rows(lapply(games_raw_2022, function(g) {
  home_score <- val(g$scores$home$total)
  away_score <- val(g$scores$away$total)
  
  winner <- if (is.na(home_score) || is.na(away_score)) {
    NA_character_
  } else if (home_score > away_score) {
    g$teams$home$name
  } else if (away_score > home_score) {
    g$teams$away$name
  } else {
    "Tie"
  }
  
  data.frame(
    game_id    = val(g$game$id),
    season     = val(g$league$season),
    stage      = val(g$game$stage),
    week       = val(g$game$week),
    date       = val(g$game$date$date),
    home_team  = val(g$teams$home$name),
    away_team  = val(g$teams$away$name),
    home_score = home_score,
    away_score = away_score,
    winner     = winner,
    venue      = val(g$game$venue$name),
    venue_city = val(g$game$venue$city),
    stringsAsFactors = FALSE
  )
}))

# ---- 5. Save the full pull (all stages) ----
write.csv(games_df_2022, "nfl_games_2022.csv", row.names = FALSE)

# ---- 6. Regular season matchups only ----
matchups_2022 <- games_df_2022 %>%
  filter(stage == "Regular Season") %>%
  select(date, week, home_team, away_team, winner, venue, venue_city)

write.csv(matchups_2022, "nfl_2022_regular_season_matchups.csv", row.names = FALSE)

# ---- 7. Checks ----
nrow(games_df_2022)                    # total rows (all stages)
table(games_df_2022$stage)             # games per stage
nrow(matchups_2022)                    # regular season, should be 272
sum(is.na(games_df_2022$venue))        # missing venues
sum(is.na(games_df_2022$venue_city))   # missing cities
sum(duplicated(games_df_2022$game_id)) # should be 0
sum(is.na(matchups_2022$winner))       # games with no winner (see note below)

head(matchups_2022, 20)
View(matchups_2022)



# Now we are going to combine all three of the seasons

matchups_all <- bind_rows(
  matchups_2022 %>% mutate(season = 2022),
  matchups_2023 %>% mutate(season = 2023),
  matchups_2024 %>% mutate(season = 2024)
)

nrow(matchups_all)   # should be 816 if all three seasons are complete (3 x 272)
write.csv(matchups_all, "nfl_matchups_2022_2024.csv", row.names = FALSE)

# Fixing the above code

matchups_2024 <- games_df %>%
  filter(stage == "Regular Season") %>%
  select(date, week, home_team, away_team, winner, venue, venue_city)

nrow(matchups_2024)   # should be 272


# Adding a loser column

matchups_all <- matchups_all %>%
  mutate(
    loser = case_when(
      winner == home_team ~ away_team,
      winner == away_team ~ home_team,
      TRUE ~ NA_character_
    ),
    result = case_when(
      winner == home_team ~ "Home win",
      winner == away_team ~ "Away win",
      TRUE ~ "Tie / no result"
    ),
    matchup = paste(away_team, "at", home_team)
  )

write.csv(matchups_all, "nfl_matchups_2022_2024.csv", row.names = FALSE)