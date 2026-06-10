#' Donnees pedologiques d'exemple — Region de Meknes, Maroc (synthetiques)
#'
#' @description
#' Jeu de donnees pedologiques synthetiques representatif de la plaine
#' agricole de Meknes en region semi-aride. Les valeurs ont ete generees
#' en respectant les gradients environnementaux caracteristiques de la zone
#' (gradient altitudinal Atlas, gradient de continentalite Est-Ouest) et les
#' plages de valeurs rapportees dans la litterature scientifique marocaine
#' (Sadiki et al. 2004 ; El Garouani et al. 2008).
#'
#' @format Un `data.frame` avec 150 observations et 7 variables :
#' \describe{
#'   \item{id}{Identifiant du point de mesure (character, ex. "SOL_001")}
#'   \item{longitude}{Longitude en degres decimaux (WGS 84, EPSG:4326)}
#'   \item{latitude}{Latitude en degres decimaux (WGS 84, EPSG:4326)}
#'   \item{altitude}{Altitude du site en metres (m)}
#'   \item{pH}{pH du sol mesure a l'eau (ratio 1:2.5), plage 6.0-8.8}
#'   \item{MO}{Teneur en matiere organique (\%), plage 0.4-5.5}
#'   \item{texture}{Classe texturale : "argileuse", "limoneuse",
#'     "sablo-limoneuse", ou "argilo-limoneuse"}
#' }
#'
#' @details
#' Les valeurs ont ete simulees avec `set.seed(2024)` en reproduisant :
#' \itemize{
#'   \item Un gradient de pH decroissant avec la latitude (sols plus acides
#'     en altitude vers le Moyen-Atlas)
#'   \item Une augmentation de la matiere organique avec la latitude et
#'     l'altitude (plus de couverture vegetale)
#'   \item Une distribution de textures coherente avec la geologie
#'     (alluvions limono-argileuses en plaine)
#' }
#'
#' @source Donnees synthetiques generees avec [set.seed(2024)].
#' Voir `data-raw/generate_data.R` pour le script de generation.
#'
#' @references
#' Sadiki, A., Bouhlassa, S., Aajoud, A. (2004). Utilisation d'un SIG et
#' de l'equation universelle de pertes en sol pour la cartographie des
#' risques d'erosion. *Bulletin de l'Institut Scientifique*, 26, 69-79.
#'
#' El Garouani, A., Chen, H., Lewis, L. (2008). Mapping soil erosion
#' hazard using remote sensing and GIS in NE Morocco.
#' *Journal of Arid Environments*, 72(4), 603-616.
#'
#' @examples
#' data(sol_exemple)
#' str(sol_exemple)
#' summary(sol_exemple[, c("pH", "MO", "altitude")])
#' table(sol_exemple$texture)
#'
#' # Visualiser la distribution du pH
#' hist(sol_exemple$pH, main = "Distribution du pH",
#'      xlab = "pH", col = "steelblue", border = "white")
"sol_exemple"


#' Dataset complet pour l'apprentissage automatique — sol + covariables
#'
#' @description
#' Combine les points de mesure pedologique [sol_exemple] avec quatre
#' covariables environnementales simulees extraites a chaque emplacement.
#' Directement utilisable avec [preprocess_data()] et [train_rf_model()].
#'
#' Les covariables sont simulees a partir de sources reelles recommandees :
#' \itemize{
#'   \item **dem** : Modele Numerique de Terrain — source : SRTM 90m
#'     (NASA/USGS, \url{https://srtm.csi.cgiar.org/})
#'   \item **pente** : Calculee depuis le MNT avec `terra::terrain()`
#'   \item **ndvi** : Indice de Vegetation Normalise — source : Sentinel-2
#'     (ESA Copernicus, \url{https://scihub.copernicus.eu/})
#'   \item **precipitation** : Precipitations annuelles moyennes — source :
#'     WorldClim v2.1 (Fick & Hijmans 2017,
#'     \url{https://www.worldclim.org/data/worldclim21.html})
#' }
#'
#' @format Un `data.frame` avec 150 observations et 10 variables :
#' \describe{
#'   \item{id}{Identifiant du point}
#'   \item{longitude}{Longitude (degres decimaux, WGS 84)}
#'   \item{latitude}{Latitude (degres decimaux, WGS 84)}
#'   \item{pH}{pH du sol (variable cible principale)}
#'   \item{MO}{Matiere organique \% (variable cible secondaire)}
#'   \item{texture}{Classe texturale (variable cible classification)}
#'   \item{dem}{Altitude en metres (MNT SRTM 90m — NASA)}
#'   \item{pente}{Pente en degres (calculee depuis le MNT)}
#'   \item{ndvi}{NDVI Sentinel-2, echelle 0-1 (ESA Copernicus)}
#'   \item{precipitation}{Precipitations annuelles moyennes en mm (WorldClim v2.1)}
#' }
#'
#' @source Donnees synthetiques avec `set.seed(2024)`.
#' Sources reelles des covariables documentees dans `@details`.
#'
#' @references
#' Fick, S.E. & Hijmans, R.J. (2017). WorldClim 2: new 1-km spatial
#' resolution climate surfaces for global land areas.
#' *International Journal of Climatology*, 37(12), 4302-4315.
#'
#' @examples
#' data(ml_dataset)
#' str(ml_dataset)
#'
#' # Correlations entre variables
#' vars_num <- c("pH", "MO", "dem", "pente", "ndvi", "precipitation")
#' round(cor(ml_dataset[, vars_num]), 2)
#'
#' # Nuage de points NDVI vs pH
#' plot(ml_dataset$ndvi, ml_dataset$pH,
#'      xlab = "NDVI", ylab = "pH",
#'      main = "NDVI vs pH du sol",
#'      pch = 19, col = "steelblue", cex = 0.7)
"ml_dataset"
