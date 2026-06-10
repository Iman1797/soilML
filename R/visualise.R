#' Visualiser une carte pedologique predite
#'
#' @description
#' Cree une carte pedologique en `ggplot2` avec une echelle de couleurs
#' viridis perceptuellement uniforme. Compatible avec les objets `SpatRaster`
#' produits par [predict_soil_map()] ou [calc_uncertainty()].
#' Exporte optionnellement en PNG.
#'
#' @param raster_pred Un `SpatRaster` (sortie de [predict_soil_map()] ou
#'   [calc_uncertainty()]).
#' @param titre Titre de la carte. Si `NULL` (defaut), utilise le nom de
#'   la couche raster.
#' @param palette Palette viridis : `"viridis"` (defaut), `"magma"`,
#'   `"plasma"`, `"inferno"`, ou `"cividis"`.
#' @param fichier_sortie Chemin optionnel pour export PNG. Par defaut : `NULL`.
#' @param largeur,hauteur Dimensions PNG en pouces. Par defaut : `7 x 5`.
#' @param verbose Logique. Par defaut : `TRUE`.
#'
#' @return Un objet `ggplot`.
#'
#' @examples
#' \dontrun{
#' # Apres prediction spatiale
#' carte_pH <- predict_soil_map(rf, raster_cov, prep)
#' p <- plot_soil_map(carte_pH, titre = "pH du sol predit — Plaine de Meknes")
#' print(p)
#'
#' # Avec export PNG
#' plot_soil_map(carte_pH, fichier_sortie = "figures/carte_pH.png")
#' }
#'
#' @seealso [predict_soil_map()], [calc_uncertainty()]
#'
#' @export
plot_soil_map <- function(raster_pred,
                          titre          = NULL,
                          palette        = "viridis",
                          fichier_sortie = NULL,
                          largeur        = 7,
                          hauteur        = 5,
                          verbose        = TRUE) {

  if (!requireNamespace("terra", quietly = TRUE)) {
    stop("Le package 'terra' est requis pour plot_soil_map().")
  }

  nom_couche <- terra::names(raster_pred)[1]
  if (is.null(titre)) titre <- paste("Carte predite :", nom_couche)

  # Convertir en data.frame pour ggplot2
  df <- as.data.frame(raster_pred, xy = TRUE)
  names(df)[3] <- "valeur"
  df <- df[!is.na(df$valeur), ]

  p <- ggplot2::ggplot(df, ggplot2::aes(x = x, y = y, fill = valeur)) +
    ggplot2::geom_raster() +
    ggplot2::scale_fill_viridis_c(
      option   = palette,
      name     = nom_couche,
      na.value = "grey90"
    ) +
    ggplot2::labs(
      title    = titre,
      x        = "Longitude",
      y        = "Latitude",
      caption  = "soilML — Cartographie numerique des sols"
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      plot.title      = ggplot2::element_text(face = "bold", hjust = 0.5, size = 13),
      plot.caption    = ggplot2::element_text(colour = "grey60", size = 8),
      legend.position = "right",
      panel.grid      = ggplot2::element_blank()
    ) +
    ggplot2::coord_equal()

  if (!is.null(fichier_sortie)) {
    dir.create(dirname(fichier_sortie), showWarnings = FALSE, recursive = TRUE)
    ggplot2::ggsave(fichier_sortie, plot = p,
                    width = largeur, height = hauteur, dpi = 150)
    if (verbose) message(sprintf("  Carte exportee : %s", fichier_sortie))
    return(invisible(p))
  }

  p
}


#' Analyser l'importance des covariables et leurs correlations
#'
#' @description
#' Produit deux graphiques diagnostiques :
#' \enumerate{
#'   \item **Importance des variables** : barplot classe des predicteurs par
#'     leur contribution a la precision du modele (metrique `%IncMSE` pour
#'     la regression, `MeanDecreaseAccuracy` pour la classification).
#'   \item **Matrice de correlation** : heatmap coloree des correlations de
#'     Pearson entre predicteurs.
#' }
#'
#' @param rf_res Objet retourne par [train_rf_model()].
#' @param prep Objet retourne par [preprocess_data()].
#' @param top_n Nombre de variables affichees dans le barplot. Par defaut : `10`.
#' @param verbose Logique. Par defaut : `TRUE`.
#'
#' @return Une liste avec :
#'   \describe{
#'     \item{`importance`}{Graphique `ggplot` de l'importance des variables.}
#'     \item{`correlation`}{Graphique `ggplot` de la matrice de correlation.}
#'   }
#'
#' @examples
#' data(ml_dataset)
#' prep <- preprocess_data(ml_dataset, cible = "pH", verbose = FALSE)
#' rf   <- train_rf_model(prep, ntree = 100, verbose = FALSE)
#' cmp  <- compare_variables(rf, prep)
#' print(cmp$importance)
#' print(cmp$correlation)
#'
#' @seealso [train_rf_model()], [evaluate_model()]
#'
#' @export
compare_variables <- function(rf_res,
                              prep,
                              top_n   = 10,
                              verbose = TRUE) {

  imp_df     <- rf_res$importance
  predicteurs <- prep$predicteurs
  train      <- prep$train

  # Colonne d'importance selon type
  col_imp <- if ("IncMSE" %in% names(imp_df)) "IncMSE" else "MeanDecreaseAccuracy"
  label_imp <- if (col_imp == "IncMSE") "% Augm. MSE" else "Diminution Precision"

  imp_top <- utils::head(imp_df, top_n)
  imp_top$variable <- factor(imp_top$variable, levels = rev(imp_top$variable))

  # Graphique importance
  g_imp <- ggplot2::ggplot(
    imp_top,
    ggplot2::aes(x = variable, y = .data[[col_imp]], fill = .data[[col_imp]])
  ) +
    ggplot2::geom_bar(stat = "identity", width = 0.7) +
    ggplot2::coord_flip() +
    ggplot2::scale_fill_viridis_c(option = "plasma", direction = -1) +
    ggplot2::labs(
      title    = paste("Importance des variables —", prep$cible),
      subtitle = paste("Metrique :", label_imp),
      x        = NULL,
      y        = label_imp,
      fill     = label_imp
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      plot.title    = ggplot2::element_text(face = "bold"),
      plot.subtitle = ggplot2::element_text(colour = "grey40"),
      legend.position = "none"
    )

  # Matrice de correlation
  mat_cor  <- stats::cor(train[, predicteurs, drop = FALSE],
                         use = "pairwise.complete.obs")
  cor_long <- as.data.frame(as.table(mat_cor), stringsAsFactors = FALSE)
  names(cor_long) <- c("Var1", "Var2", "Correlation")

  g_cor <- ggplot2::ggplot(
    cor_long,
    ggplot2::aes(x = Var1, y = Var2, fill = Correlation)
  ) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.5) +
    ggplot2::scale_fill_gradient2(
      low      = "#d73027",
      mid      = "white",
      high     = "#1a9850",
      midpoint = 0,
      limits   = c(-1, 1),
      name     = "Pearson r"
    ) +
    ggplot2::geom_text(ggplot2::aes(label = round(Correlation, 2)),
                       size = 3, colour = "grey20") +
    ggplot2::labs(
      title = "Matrice de correlation des predicteurs",
      x     = NULL,
      y     = NULL
    ) +
    ggplot2::theme_minimal(base_size = 10) +
    ggplot2::theme(
      axis.text.x  = ggplot2::element_text(angle = 45, hjust = 1),
      plot.title   = ggplot2::element_text(face = "bold")
    )

  if (verbose) {
    message("=== soilML :: compare_variables() ===")
    message(sprintf("  Variable la plus importante : %s", imp_top$variable[nrow(imp_top)]))
  }

  list(importance = g_imp, correlation = g_cor)
}
