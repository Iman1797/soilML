#' Charger et harmoniser des rasters de covariables environnementales
#'
#' @description
#' Lit plusieurs fichiers raster (GeoTIFF, NetCDF...), les reprojete dans
#' un CRS commun et les resample a une resolution commune, puis les empile
#' dans un seul `SpatRaster` multi-couches.
#'
#' **Covariables typiques pour la cartographie des sols au Maroc :**
#' \itemize{
#'   \item **DEM/Altitude** : MNT SRTM 90m — NASA/USGS
#'     (`https://srtm.csi.cgiar.org/`)
#'   \item **Pente** : derivee du MNT via `terra::terrain()`
#'   \item **NDVI** : indice de vegetation Sentinel-2 — ESA Copernicus
#'     (`https://scihub.copernicus.eu/`)
#'   \item **Precipitations** : WorldClim v2.1 — Fick & Hijmans (2017)
#'     (`https://www.worldclim.org/data/worldclim21.html`)
#' }
#'
#' @param fichiers Vecteur nomme de chemins vers les fichiers raster.
#'   Les noms seront utilises comme noms de couches dans la pile finale
#'   (ex. `c(dem="srtm.tif", ndvi="ndvi.tif")`).
#' @param crs_cible CRS cible comme entier EPSG. Par defaut : `4326` (WGS 84).
#' @param resolution_cible Resolution spatiale en degres. Si `NULL` (defaut),
#'   utilise la resolution du premier raster.
#' @param methode_resample Methode de resampling passee a `terra::resample()`.
#'   Par defaut : `"bilinear"`.
#' @param verbose Logique ; afficher la progression. Par defaut : `TRUE`.
#'
#' @return Un `SpatRaster` avec autant de couches que de fichiers en entree,
#'   tous harmonises (meme CRS, meme etendue, meme resolution).
#'
#' @examples
#' \dontrun{
#' # Exemple avec des rasters reels de la region de Meknes
#' rasters <- load_covariates(
#'   c(dem           = "data/srtm_meknes_90m.tif",
#'     ndvi          = "data/sentinel2_ndvi_2023.tif",
#'     precipitation = "data/worldclim_prec_maroc.tif",
#'     pente         = "data/srtm_slope_meknes.tif")
#' )
#' print(rasters)
#' terra::plot(rasters)
#' }
#'
#' @references
#' Fick, S.E. & Hijmans, R.J. (2017). WorldClim 2: new 1km spatial
#' resolution climate surfaces for global land areas.
#' *International Journal of Climatology*, 37(12), 4302-4315.
#'
#' @seealso [extract_covariates()]
#'
#' @export
load_covariates <- function(fichiers,
                            crs_cible        = 4326,
                            resolution_cible = NULL,
                            methode_resample = "bilinear",
                            verbose          = TRUE) {

  if (!requireNamespace("terra", quietly = TRUE)) {
    stop("Le package 'terra' est requis pour load_covariates().\nInstallez-le avec : install.packages('terra')")
  }

  if (length(fichiers) == 0) {
    stop("'fichiers' doit contenir au moins un chemin raster.")
  }

  if (is.null(names(fichiers))) {
    names(fichiers) <- tools::file_path_sans_ext(basename(fichiers))
  }

  rasters <- vector("list", length(fichiers))
  for (i in seq_along(fichiers)) {
    if (!file.exists(fichiers[i])) {
      stop(sprintf("Fichier raster introuvable : %s", fichiers[i]))
    }
    r <- terra::rast(fichiers[i])
    terra::names(r) <- names(fichiers)[i]
    rasters[[i]] <- r
    if (verbose) {
      message(sprintf("  Lu : %-15s | %d x %d pixels | CRS : %s",
                      names(fichiers)[i],
                      terra::nrow(r), terra::ncol(r),
                      terra::crs(r, describe = TRUE)$code))
    }
  }

  crs_str <- paste0("EPSG:", crs_cible)
  ref <- terra::project(rasters[[1]], crs_str)
  if (!is.null(resolution_cible)) terra::res(ref) <- resolution_cible

  harmonises <- lapply(seq_along(rasters), function(i) {
    r_proj <- terra::project(rasters[[i]], crs_str)
    if (i == 1) return(r_proj)
    terra::resample(r_proj, ref, method = methode_resample)
  })

  pile <- do.call(c, harmonises)

  if (verbose) {
    message("=== soilML :: load_covariates() ===")
    message(sprintf("  Couches     : %d  (%s)",
                    terra::nlyr(pile),
                    paste(terra::names(pile), collapse = ", ")))
    message(sprintf("  Resolution  : %.5f x %.5f",
                    terra::res(pile)[1], terra::res(pile)[2]))
    message(sprintf("  CRS         : EPSG:%d", crs_cible))
  }

  pile
}
