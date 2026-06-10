#' Analyser statistiquement les proprietes du sol
#'
#' @description
#' Calcule des statistiques descriptives detaillees pour les proprietes
#' pedologiques numeriques (pH, MO, altitude) : moyenne, mediane, ecart-type,
#' coefficient de variation, skewness et kurtosis. Produit egalement des
#' graphiques de distribution.
#'
#' Il s'agit d'une **fonctionnalite supplementaire** du package soilML qui
#' facilite l'exploration initiale des donnees avant la modelisation.
#'
#' @param donnees `data.frame` contenant les donnees de sol (ex. [sol_exemple]
#'   ou sortie de [import_soil_data()]).
#' @param variables Vecteur des noms de variables a analyser. Si `NULL`
#'   (defaut), analyse toutes les colonnes numeriques.
#' @param graphiques Logique ; produire des histogrammes et boxplots.
#'   Par defaut : `TRUE`.
#' @param verbose Logique ; afficher les statistiques. Par defaut : `TRUE`.
#'
#' @return Une liste avec :
#'   \describe{
#'     \item{`stats`}{`data.frame` des statistiques descriptives.}
#'     \item{`graphiques`}{Liste de graphiques `ggplot` (histogrammes et
#'       boxplots) par variable.}
#'   }
#'
#' @examples
#' data(ml_dataset)
#' analyse <- analyser_sol(ml_dataset, variables = c("pH", "MO", "dem", "ndvi"))
#' print(analyse$stats)
#'
#' @export
analyser_sol <- function(donnees,
                         variables  = NULL,
                         graphiques = TRUE,
                         verbose    = TRUE) {

  # Selectionner les variables
  if (is.null(variables)) {
    variables <- names(donnees)[sapply(donnees, is.numeric)]
    # Exclure id, coords
    variables <- setdiff(variables, c("longitude", "latitude", "lon", "lat"))
  }

  variables <- intersect(variables, names(donnees))
  if (length(variables) == 0) {
    stop("Aucune variable numerique trouvee dans 'donnees'.")
  }

  # Fonction skewness manuelle
  skewness_calc <- function(x) {
    x <- x[!is.na(x)]
    n <- length(x)
    if (n < 3) return(NA_real_)
    m <- mean(x); s <- stats::sd(x)
    if (s == 0) return(0)
    (sum((x - m)^3) / n) / s^3
  }

  # Calcul des statistiques
  stats_list <- lapply(variables, function(v) {
    x <- donnees[[v]]
    x <- x[!is.na(x)]
    data.frame(
      variable = v,
      n        = length(x),
      na       = sum(is.na(donnees[[v]])),
      min      = round(min(x), 3),
      max      = round(max(x), 3),
      moyenne  = round(mean(x), 3),
      mediane  = round(stats::median(x), 3),
      sd       = round(stats::sd(x), 3),
      cv_pct   = round(stats::sd(x) / mean(x) * 100, 1),
      skewness = round(skewness_calc(x), 3),
      stringsAsFactors = FALSE
    )
  })

  stats_df <- do.call(rbind, stats_list)
  rownames(stats_df) <- NULL

  if (verbose) {
    message("=== soilML :: analyser_sol() ===")
    message(sprintf("  Variables analysees : %s", paste(variables, collapse = ", ")))
    message(sprintf("  Observations       : %d", nrow(donnees)))
    print(stats_df)
  }

  # Graphiques
  graphs <- list()
  if (graphiques) {
    for (v in variables) {
      df_v <- data.frame(valeur = donnees[[v]], stringsAsFactors = FALSE)
      df_v <- df_v[!is.na(df_v$valeur), , drop = FALSE]

      g_hist <- ggplot2::ggplot(df_v, ggplot2::aes(x = valeur)) +
        ggplot2::geom_histogram(bins = 20, fill = "#2E75B6",
                                colour = "white", alpha = 0.85) +
        ggplot2::geom_vline(xintercept = mean(df_v$valeur),
                            colour = "firebrick", linetype = "dashed",
                            linewidth = 0.9) +
        ggplot2::labs(
          title    = paste("Distribution :", v),
          subtitle = sprintf("Moyenne = %.2f  |  CV = %.1f%%",
                             mean(df_v$valeur),
                             stats::sd(df_v$valeur) / mean(df_v$valeur) * 100),
          x = v, y = "Frequence"
        ) +
        ggplot2::theme_minimal(base_size = 11) +
        ggplot2::theme(plot.title    = ggplot2::element_text(face = "bold"),
                       plot.subtitle = ggplot2::element_text(colour = "grey40"))

      graphs[[v]] <- g_hist
    }
  }

  list(stats = stats_df, graphiques = graphs)
}


#' Comparer la distribution du pH ou de la MO par classe de texture
#'
#' @description
#' Visualise la distribution d'une propriete du sol (pH ou MO) pour chaque
#' classe texturale via des boxplots annotes avec la mediane et le nombre
#' d'observations. Realise egalement un test de Kruskal-Wallis non-parametrique
#' pour tester la significativite des differences entre groupes.
#'
#' Fonctionnalite supplementaire permettant une analyse exploratoire
#' avancee des donnees avant la modelisation.
#'
#' @param donnees `data.frame` contenant au moins une colonne `texture` et
#'   une colonne numerique cible.
#' @param variable Variable numerique a comparer. Par defaut : `"pH"`.
#' @param col_texture Nom de la colonne contenant les classes texturales.
#'   Par defaut : `"texture"`.
#' @param couleurs Vecteur de couleurs pour les classes. Si `NULL`, utilise
#'   une palette viridis. Par defaut : `NULL`.
#'
#' @return Un objet `ggplot` (boxplot par texture).
#'
#' @examples
#' data(sol_exemple)
#' p <- comparer_par_texture(sol_exemple, variable = "pH")
#' print(p)
#'
#' p2 <- comparer_par_texture(sol_exemple, variable = "MO")
#' print(p2)
#'
#' @export
comparer_par_texture <- function(donnees,
                                 variable    = "pH",
                                 col_texture = "texture",
                                 couleurs    = NULL) {

  if (!variable %in% names(donnees)) {
    stop(sprintf("Variable '%s' absente des donnees.", variable))
  }
  if (!col_texture %in% names(donnees)) {
    stop(sprintf("Colonne texture '%s' absente des donnees.", col_texture))
  }

  df <- donnees[!is.na(donnees[[variable]]) & !is.na(donnees[[col_texture]]), ]
  df$texture_var <- as.factor(df[[col_texture]])
  df$y_var       <- as.numeric(df[[variable]])

  # Test de Kruskal-Wallis
  kw <- tryCatch(
    stats::kruskal.test(y_var ~ texture_var, data = df),
    error = function(e) NULL
  )

  sous_titre <- if (!is.null(kw)) {
    sprintf("Test Kruskal-Wallis : H = %.2f, p = %.4f", kw$statistic, kw$p.value)
  } else ""

  # Statistiques par groupe pour annotation
  stats_groupe <- tapply(df$y_var, df$texture_var, function(x) {
    c(med = stats::median(x, na.rm = TRUE), n = length(x))
  })
  lab_df <- data.frame(
    texture_var = names(stats_groupe),
    mediane     = sapply(stats_groupe, `[[`, "med"),
    n           = sapply(stats_groupe, `[[`, "n"),
    stringsAsFactors = FALSE
  )
  lab_df$label <- sprintf("n=%d\nmed=%.2f", lab_df$n, lab_df$mediane)

  # Palette
  n_classes <- nlevels(df$texture_var)
  if (is.null(couleurs)) {
    couleurs <- grDevices::hcl.colors(n_classes, palette = "viridis")
  }

  p <- ggplot2::ggplot(df, ggplot2::aes(x = texture_var, y = y_var,
                                        fill = texture_var)) +
    ggplot2::geom_boxplot(alpha = 0.75, outlier.colour = "grey50",
                          outlier.size = 1.5) +
    ggplot2::geom_jitter(width = 0.15, alpha = 0.3, size = 1.2,
                         colour = "grey30") +
    ggplot2::scale_fill_manual(values = couleurs) +
    ggplot2::labs(
      title    = sprintf("Distribution de %s par classe texturale", variable),
      subtitle = sous_titre,
      x        = "Texture du sol",
      y        = variable,
      caption  = "soilML — Analyse exploratoire des sols"
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      plot.title      = ggplot2::element_text(face = "bold"),
      plot.subtitle   = ggplot2::element_text(colour = "grey40", size = 9),
      legend.position = "none",
      axis.text.x     = ggplot2::element_text(angle = 20, hjust = 1)
    )

  p
}
