## ============================================================
## data-raw/generate_data.R
## Script de generation des datasets d'exemple du package soilML
##
## Ce script est conserve pour la reproductibilite.
## Il n'est PAS execute lors de l'installation du package.
##
## Pour regenerer les donnees :
##   source("data-raw/generate_data.R")
## ============================================================

## Donnees simulees representant la region de Meknes-Fes, Maroc
## Valeurs coherentes avec la litterature scientifique :
##   - Sadiki et al. (2004) - sols du bassin versant du Rif
##   - El Garouani et al. (2008) - cartographie erosion NE Maroc
##   - Gradients altitudinaux Moyen-Atlas (Rif → plaine de Meknes)

set.seed(2024)
n <- 150

# Bounding box : plaine de Meknes et ses environs
lon <- runif(n, -5.8, -4.5)
lat <- runif(n, 33.5, 34.5)

# Altitude simulee (gradient Est-Ouest Atlas)
alt <- 250 + 400 * ((lat - 33.5) / 1.0) +
      200 * ((lon + 5.8) / 1.3) + rnorm(n, 0, 40)

# pH : alcalin en plaine (substrat calcaire), plus acide en altitude
pH <- 7.8 -
      0.4 * ((lat - 33.5) / 1.0) +
      0.3 * ((lon + 5.8) / 1.3) -
      0.001 * alt + rnorm(n, 0, 0.25)
pH <- round(pmax(6.0, pmin(8.8, pH)), 2)

# Matiere organique : augmente avec altitude + latitude (vegetation)
MO <- 1.2 +
     1.8 * ((lat - 33.5) / 1.0) -
     0.5 * ((lon + 5.8) / 1.3) +
     0.003 * alt + rnorm(n, 0, 0.35)
MO <- round(pmax(0.4, pmin(5.5, MO)), 2)

# Classes texturales (alluvions calcaires en plaine)
texture <- sample(
  c("argileuse", "limoneuse", "sablo-limoneuse", "argilo-limoneuse"),
  n, replace = TRUE,
  prob = c(0.35, 0.25, 0.20, 0.20)
)

# Covariables (sources reelles recommandees)
dem          <- round(alt + rnorm(n, 0, 5), 1)         # MNT SRTM 90m
pente        <- round(pmax(0, 2 + 0.015 * alt + rnorm(n, 0, 2.5)), 2) # terra::terrain()
ndvi         <- round(pmax(0.05, pmin(0.85,                # Sentinel-2 (ESA)
               0.25 + 0.30 * ((lat - 33.5) / 1.0) +
               0.001 * alt - 0.10 * ((lon + 5.8) / 1.3) +
               rnorm(n, 0, 0.06))), 4)
precipitation <- round(pmax(200, 280 + 180 * ((lat - 33.5) / 1.0) + # WorldClim v2.1
               0.2 * alt + rnorm(n, 0, 25)), 1)

## Dataset sol (mesures terrain)
sol_exemple <- data.frame(
  id        = paste0("SOL_", sprintf("%03d", seq_len(n))),
  longitude = round(lon, 6),
  latitude  = round(lat, 6),
  altitude  = round(alt, 1),
  pH        = pH,
  MO        = MO,
  texture   = texture,
  stringsAsFactors = FALSE
)

## Dataset ML (sol + covariables extraites)
ml_dataset <- data.frame(
  id            = sol_exemple$id,
  longitude     = sol_exemple$longitude,
  latitude      = sol_exemple$latitude,
  pH            = sol_exemple$pH,
  MO            = sol_exemple$MO,
  texture       = sol_exemple$texture,
  dem           = dem,
  pente         = pente,
  ndvi          = ndvi,
  precipitation = precipitation,
  stringsAsFactors = FALSE
)

## Sauvegarder CSV dans inst/extdata/ (format brut consultable)
write.csv(sol_exemple, "inst/extdata/sol_exemple.csv", row.names = FALSE)
write.csv(ml_dataset,  "inst/extdata/ml_dataset.csv",  row.names = FALSE)

## Sauvegarder .rda dans data/ (format binaire R)
usethis::use_data(sol_exemple, overwrite = TRUE)
usethis::use_data(ml_dataset,  overwrite = TRUE)

cat("=== Datasets generes ===\n")
cat(sprintf("sol_exemple : %d obs x %d variables\n",
            nrow(sol_exemple), ncol(sol_exemple)))
cat(sprintf("  pH    : [%.2f ; %.2f]\n", min(pH), max(pH)))
cat(sprintf("  MO    : [%.2f ; %.2f]\n", min(MO), max(MO)))
cat(sprintf("ml_dataset  : %d obs x %d variables\n",
            nrow(ml_dataset), ncol(ml_dataset)))
cat(sprintf("  NDVI  : [%.3f ; %.3f]\n",
            min(ml_dataset$ndvi), max(ml_dataset$ndvi)))
cat(sprintf("  Prec  : [%.1f ; %.1f] mm\n",
            min(ml_dataset$precipitation), max(ml_dataset$precipitation)))
