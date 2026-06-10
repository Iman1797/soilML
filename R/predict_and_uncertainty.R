#' Prediction spatiale des proprietes du sol sur une grille raster
#'
#' @description
#' Applique le modele Random Forest entraine sur l'ensemble d'un raster de
#' covariables pour produire une carte continue de prediction d'une propriete
#' du sol. Exporte optionnellement le resultat en GeoTIFF.
#'
#' **Sources raster recommandees :**
#' - MNT : SRTM 90m (NASA, https://srtm.csi.cgiar.org)
#' - NDVI : Sentinel-2 (ESA Copernicus, https://scihub.copernicus.eu)
#' - Precipitations : WorldClim v2.1 (https://www.worldclim.org)
#' - Pente : calculee depuis le MNT avec `terra::terrain()`
#'
#' @param rf_res Objet retourne par [train_rf_model()].
#' @param raster_cov `SpatRaster` (package terra) avec les couches covariables.
#'   Les noms des couches doivent correspondre a `prep$predicteurs`.
#' @param prep Objet retourne par [preprocess_data()] pour recuperer les
#'   predicteurs et les parametres de normalisation.
#' @param fichier_sortie Chemin optionnel pour exporter le raster predit
#'   en GeoTIFF (ex. `"output/pH_carte.tif"`). Par defaut : `NULL`.
#' @param verbose Logique. Par defaut : `TRUE`.
#'
#' @return Un `SpatRaster` avec une couche contenant la propriete du sol predite.
#'
#' @examples
#' \dontrun{
#' # Avec des donnees raster reelles
#' library(terra)
#' raster_cov <- rast(c("dem.tif", "ndvi.tif", "precipitation.tif", "pente.tif"))
#' names(raster_cov) <- c("dem", "ndvi", "precipitation", "pente")
#'
#' data(ml_dataset)
#' prep     <- preprocess_data(ml_dataset, cible = "pH", verbose = FALSE)
#' rf       <- train_rf_model(prep, ntree = 300, verbose = FALSE)
#' carte_pH <- predict_soil_map(rf, raster_cov, prep,
#'                              fichier_sortie = "output/pH_carte.tif")
#' }
#'
#' @seealso [calc_uncertainty()], [plot_soil_map()]
#'
#' @export
predict_soil_map <- function(rf_res,
                             raster_cov,
                             prep,
                             fichier_sortie = NULL,
                             verbose        = TRUE) {

  if (!requireNamespace("terra", quietly = TRUE)) {
    stop("Le package 'terra' est requis pour predict_soil_map().\nInstallez-le avec : install.packages('terra')")
  }

  modele     <- rf_res$modele
  predicteurs <- prep$predicteurs
  cible      <- prep$cible

  absents <- setdiff(predicteurs, terra::names(raster_cov))
  if (length(absents) > 0) {
    stop(sprintf("Couche(s) manquante(s) dans le raster : %s",
                 paste(absents, collapse = ", ")))
  }

  pile <- raster_cov[[predicteurs]]

  # Appliquer la normalisation si utilisee pendant le preprocessing
  if (!is.null(prep$params_norm)) {
    mn <- prep$params_norm$moyenne
    sd <- prep$params_norm$ecart_type
    for (lyr in predicteurs) {
      pile[[lyr]] <- (pile[[lyr]] - mn[lyr]) / sd[lyr]
    }
  }

  if (verbose) {
    message(sprintf("  Prediction de '%s' sur raster %d x %d...",
                    cible, terra::nrow(pile), terra::ncol(pile)))
  }

  carte <- terra::predict(pile, modele, type = "response", na.rm = TRUE)
  terra::names(carte) <- cible

  if (!is.null(fichier_sortie)) {
    dir.create(dirname(fichier_sortie), showWarnings = FALSE, recursive = TRUE)
    terra::writeRaster(carte, fichier_sortie, overwrite = TRUE)
    if (verbose) message(sprintf("  Carte sauvegardee : %s", fichier_sortie))
  }

  if (verbose) {
    plage <- range(terra::values(carte), na.rm = TRUE)
    message(sprintf("  Plage predite : [%.3f ; %.3f]", plage[1], plage[2]))
  }

  carte
}


#' Estimer l'incertitude des predictions par la variance inter-arbres
#'
#' @description
#' Calcule l'ecart-type pixel par pixel des predictions de chaque arbre
#' individuel du Random Forest. Une incertitude elevee indique que les arbres
#' ne sont pas d'accord — typiquement dans des zones eloignees des points
#' d'echantillonnage ou avec des environnements peu representes dans le jeu
#' d'entrainement.
#'
#' @param rf_res Objet retourne par [train_rf_model()] (mode regression
#'   uniquement).
#' @param raster_cov `SpatRaster` de covariables.
#' @param prep Objet retourne par [preprocess_data()].
#' @param fichier_sortie Chemin optionnel pour export GeoTIFF. Par defaut : `NULL`.
#' @param verbose Logique. Par defaut : `TRUE`.
#'
#' @return Un `SpatRaster` avec l'ecart-type des predictions par arbre.
#'
#' @examples
#' \dontrun{
#' unc <- calc_uncertainty(rf, raster_cov, prep,
#'                         fichier_sortie = "output/pH_incertitude.tif")
#' plot_soil_map(unc, titre = "Incertitude de prediction (ecart-type)")
#' }
#'
#' @seealso [predict_soil_map()]
#'
#' @export
calc_uncertainty <- function(rf_res,
                             raster_cov,
                             prep,
                             fichier_sortie = NULL,
                             verbose        = TRUE) {

  if (!requireNamespace("terra", quietly = TRUE)) {
    stop("Le package 'terra' est requis pour calc_uncertainty().")
  }

  if (rf_res$parametres$type == "classification") {
    stop("calc_uncertainty() est disponible uniquement pour la regression.")
  }

  modele     <- rf_res$modele
  predicteurs <- prep$predicteurs

  pile <- raster_cov[[predicteurs]]

  if (!is.null(prep$params_norm)) {
    mn <- prep$params_norm$moyenne
    sd <- prep$params_norm$ecart_type
    for (lyr in predicteurs) {
      pile[[lyr]] <- (pile[[lyr]] - mn[lyr]) / sd[lyr]
    }
  }

  df_rast   <- terra::as.data.frame(pile, xy = FALSE, na.rm = FALSE)
  idx_valide <- which(complete.cases(df_rast))
  df_valide  <- df_rast[idx_valide, , drop = FALSE]

  if (verbose) {
    message(sprintf("  Calcul d'incertitude pour %d pixels valides...",
                    nrow(df_valide)))
  }

  preds_arbres <- randomForest:::predict.randomForest(
    modele, newdata = df_valide, predict.all = TRUE
  )$individual

  sd_vals <- apply(preds_arbres, 1, stats::sd)

  toutes_vals <- rep(NA_real_, nrow(df_rast))
  toutes_vals[idx_valide] <- sd_vals

  raster_unc <- terra::rast(pile[[1]])
  terra::values(raster_unc) <- toutes_vals
  terra::names(raster_unc)  <- paste0(prep$cible, "_incertitude")

  if (!is.null(fichier_sortie)) {
    dir.create(dirname(fichier_sortie), showWarnings = FALSE, recursive = TRUE)
    terra::writeRaster(raster_unc, fichier_sortie, overwrite = TRUE)
    if (verbose) message(sprintf("  Incertitude sauvegardee : %s", fichier_sortie))
  }

  if (verbose) {
    plage <- range(terra::values(raster_unc), na.rm = TRUE)
    message(sprintf("  Plage incertitude : [%.4f ; %.4f]", plage[1], plage[2]))
  }

  raster_unc
}
