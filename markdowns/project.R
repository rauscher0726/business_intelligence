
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