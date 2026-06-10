#' Extraire les valeurs des covariables raster aux points de mesure du sol
#'
#' @description
#' Extrait la valeur de chaque couche d'un `SpatRaster` aux emplacements
#' des points de mesure pedologique, puis fusionne ces valeurs avec le
#' tableau de donnees sol pour produire un dataset complet pret pour
#' l'entrainement du modele Random Forest.
#'
#' Cette etape realise le lien entre :
#' \itemize{
#'   \item Les **mesures terrain** (pH, MO, texture) aux points GPS
#'   \item Les **covariables environnementales** issues de sources satellite
#'     ou modelisees (DEM, NDVI, precipitations, pente)
#' }
#'
#' @param sol_sf Objet `sf` avec geometrie POINT (sortie de
#'   [import_soil_data()]).
#' @param pile_cov `SpatRaster` multi-couches de covariables (sortie de
#'   [load_covariates()]).
#' @param supprimer_na Logique ; si `TRUE` (defaut), supprime les lignes
#'   avec des valeurs NA dans les covariables extraites.
#' @param verbose Logique ; afficher un resume. Par defaut : `TRUE`.
#'
#' @return Un `data.frame` contenant toutes les variables sol originales
#'   plus une colonne par couche covariable. C'est le dataset d'entree
#'   pour [preprocess_data()].
#'
#' @examples
#' \dontrun{
#' # Workflow complet
#' sol    <- import_soil_data("terrain/sol_meknes.csv")
#' rasters <- load_covariates(c(dem  = "rasters/srtm.tif",
#'                              ndvi = "rasters/ndvi.tif",
#'                              precipitation = "rasters/worldclim.tif",
#'                              pente = "rasters/slope.tif"))
#' dataset_ml <- extract_covariates(sol$spatial, rasters)
#' head(dataset_ml)
#' }
#'
#' @seealso [import_soil_data()], [load_covariates()], [preprocess_data()]
#'
#' @export
extract_covariates <- function(sol_sf,
                               pile_cov,
                               supprimer_na = TRUE,
                               verbose      = TRUE) {

  if (!requireNamespace("terra", quietly = TRUE)) {
    stop("Le package 'terra' est requis pour extract_covariates().")
  }
  if (!requireNamespace("sf", quietly = TRUE)) {
    stop("Le package 'sf' est requis pour extract_covariates().")
  }

  if (!inherits(sol_sf, "sf")) {
    stop("'sol_sf' doit etre un objet sf. Utilisez import_soil_data() d'abord.")
  }

  # Reprojection si CRS different
  crs_raster <- terra::crs(pile_cov)
  crs_sf     <- sf::st_crs(sol_sf)$wkt
  if (!identical(crs_raster, crs_sf)) {
    if (verbose) message("  Reprojection des points sol vers le CRS du raster...")
    sol_sf <- sf::st_transform(sol_sf, crs = terra::crs(pile_cov))
  }

  # Conversion en SpatVector pour extraction
  sv <- terra::vect(sol_sf)

  # Extraction
  valeurs <- terra::extract(pile_cov, sv, ID = FALSE)

  # Fusionner avec donnees sol (sans geometrie)
  sol_df <- as.data.frame(sf::st_drop_geometry(sol_sf))
  resultat <- dplyr::bind_cols(sol_df, valeurs)

  # Supprimer NA
  n_avant <- nrow(resultat)
  if (supprimer_na) {
    noms_cov <- terra::names(pile_cov)
    resultat <- resultat[complete.cases(resultat[, noms_cov, drop = FALSE]), ]
  }
  n_supprimes <- n_avant - nrow(resultat)

  if (verbose) {
    message("=== soilML :: extract_covariates() ===")
    message(sprintf("  Points sol     : %d", n_avant))
    message(sprintf("  Apres nettoyage: %d  (supprimes: %d)",
                    nrow(resultat), n_supprimes))
    message(sprintf("  Covariables    : %s",
                    paste(terra::names(pile_cov), collapse = ", ")))
    message(sprintf("  Colonnes total : %d", ncol(resultat)))
  }

  resultat
}
