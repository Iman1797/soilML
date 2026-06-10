#' soilML: Prediction des Proprietes du Sol par Apprentissage Automatique
#'
#' @description
#' Le package **soilML** fournit un workflow complet et reproductible pour la
#' **cartographie numerique des sols** (Digital Soil Mapping) en utilisant
#' le machine learning.
#'
#' ## Workflow principal
#'
#' ```
#' import_soil_data()      # 1. Importer les donnees terrain (CSV/Excel)
#'       |
#' load_covariates()       # 2. Charger les rasters covariables
#'       |
#' extract_covariates()    # 3. Extraire valeurs raster aux points sol
#'       |
#' preprocess_data()       # 4. Normaliser, split train/test
#'       |
#' train_rf_model()        # 5. Entrainer le modele Random Forest
#'       |
#' evaluate_model()        # 6. Evaluer RMSE, R2, MAE
#'       |
#' predict_soil_map()      # 7. Prediction spatiale sur grille raster
#'       |
#' calc_uncertainty()      # 8. Carte d'incertitude (SD inter-arbres)
#'       |
#' plot_soil_map()         # 9. Visualisation cartes pedologiques
#'       |
#' generate_report()       # 10. Rapport HTML automatique
#' ```
#'
#' ## Sources de donnees supportees
#'
#' - **Terrain** : CSV, Excel (.xlsx/.xls) avec colonnes latitude/longitude
#' - **Elevation** : MNT SRTM 90m (NASA/USGS)
#' - **Vegetation** : NDVI derive de Sentinel-2 (ESA Copernicus)
#' - **Precipitations** : WorldClim v2.1 (Fick & Hijmans 2017)
#' - **Pente** : Calculee depuis le MNT via GDAL/terra
#'
#' ## Proprietes du sol predites
#'
#' - **pH** (unite pH, regression)
#' - **Matiere organique - MO** (%, regression)
#' - **Texture** (classe, classification)
#'
#' @references
#' Breiman, L. (2001). Random Forests. *Machine Learning*, 45(1), 5-32.
#' doi:10.1023/A:1010933404324
#'
#' McBratney, A.B., Mendonca Santos, M.L., Minasny, B. (2003). On digital
#' soil mapping. *Geoderma*, 117(1-2), 3-52.
#'
#' Fick, S.E., Hijmans, R.J. (2017). WorldClim 2: new 1km spatial resolution
#' climate surfaces for global land areas. *International Journal of
#' Climatology*, 37(12), 4302-4315.
#'
#' @docType package
#' @name soilML-package
#' @aliases soilML
NULL
