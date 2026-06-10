#' Evaluer les performances du modele Random Forest sur le jeu de test
#'
#' @description
#' Applique le modele entraine sur le jeu de test et calcule les metriques
#' de performance standard pour la regression du sol :
#'
#' - **RMSE** (Root Mean Square Error) : erreur quadratique moyenne, meme
#'   unite que la variable cible
#' - **MAE** (Mean Absolute Error) : erreur absolue moyenne
#' - **R²** (coefficient de determination) : part de variance expliquee,
#'   entre -Inf et 1 (1 = perfect)
#' - **Biais** : sous-estimation ou sur-estimation systematique
#'
#' Produit aussi des graphiques de validation (`ggplot2`) : nuage de points
#' Observe vs Predit et graphique des residus.
#'
#' @param rf_res Objet retourne par [train_rf_model()].
#' @param prep Objet retourne par [preprocess_data()].
#' @param graphiques Logique ; produire les graphiques de validation.
#'   Par defaut : `TRUE`.
#' @param verbose Logique ; afficher les metriques. Par defaut : `TRUE`.
#'
#' @return Une liste avec :
#'   \describe{
#'     \item{`metriques`}{`data.frame` avec RMSE, MAE, R2, Biais.}
#'     \item{`predictions`}{`data.frame` avec valeurs observees, predites
#'       et residus.}
#'     \item{`graphiques`}{Liste de deux objets `ggplot` : `obs_pred` et
#'       `residus`.}
#'   }
#'
#' @examples
#' data(ml_dataset)
#' prep <- preprocess_data(ml_dataset, cible = "pH", verbose = FALSE)
#' rf   <- train_rf_model(prep, ntree = 100, verbose = FALSE)
#' eval <- evaluate_model(rf, prep)
#' print(eval$metriques)
#'
#' @seealso [train_rf_model()], [compare_variables()]
#'
#' @export
evaluate_model <- function(rf_res,
                           prep,
                           graphiques = TRUE,
                           verbose    = TRUE) {

  modele     <- rf_res$modele
  predicteurs <- prep$predicteurs
  cible      <- prep$cible
  test       <- prep$test

  x_test <- test[, predicteurs, drop = FALSE]
  y_obs  <- test[[cible]]

  y_pred <- stats::predict(modele, newdata = x_test)

  # Metriques (regression)
  if (rf_res$parametres$type == "regression") {
    residus <- as.numeric(y_obs) - as.numeric(y_pred)
    rmse  <- sqrt(mean(residus^2, na.rm = TRUE))
    mae   <- mean(abs(residus), na.rm = TRUE)
    biais <- mean(residus, na.rm = TRUE)
    ss_res <- sum(residus^2, na.rm = TRUE)
    ss_tot <- sum((y_obs - mean(y_obs, na.rm = TRUE))^2, na.rm = TRUE)
    r2    <- 1 - ss_res / ss_tot

    metriques <- data.frame(
      metrique = c("RMSE", "MAE", "R2", "Biais"),
      valeur   = round(c(rmse, mae, r2, biais), 4),
      stringsAsFactors = FALSE
    )
  } else {
    y_pred_char <- as.character(y_pred)
    y_obs_char  <- as.character(y_obs)
    precision   <- mean(y_obs_char == y_pred_char, na.rm = TRUE)
    metriques <- data.frame(
      metrique = "Precision",
      valeur   = round(precision, 4),
      stringsAsFactors = FALSE
    )
    residus <- rep(NA_real_, length(y_obs))
  }

  pred_df <- data.frame(
    observe  = as.numeric(y_obs),
    predit   = as.numeric(y_pred),
    residu   = as.numeric(residus)
  )

  if (verbose) {
    message("=== soilML :: evaluate_model() ===")
    message(sprintf("  Cible      : %s  |  Obs test : %d", cible, nrow(test)))
    for (i in seq_len(nrow(metriques))) {
      message(sprintf("  %-8s : %.4f", metriques$metrique[i], metriques$valeur[i]))
    }
  }

  # Graphiques ggplot2
  graphs <- list()
  if (graphiques && rf_res$parametres$type == "regression") {
    r2_val   <- metriques$valeur[metriques$metrique == "R2"]
    rmse_val <- metriques$valeur[metriques$metrique == "RMSE"]

    g1 <- ggplot2::ggplot(pred_df,
                          ggplot2::aes(x = observe, y = predit)) +
      ggplot2::geom_point(colour = "#2E75B6", alpha = 0.7, size = 2.5) +
      ggplot2::geom_abline(slope = 1, intercept = 0,
                           colour = "firebrick", linetype = "dashed",
                           linewidth = 0.9) +
      ggplot2::labs(
        title    = paste("Observe vs Predit —", cible),
        subtitle = sprintf("R² = %.3f  |  RMSE = %.3f", r2_val, rmse_val),
        x = paste("Observe :", cible),
        y = paste("Predit :", cible)
      ) +
      ggplot2::theme_minimal(base_size = 12) +
      ggplot2::theme(plot.title    = ggplot2::element_text(face = "bold"),
                     plot.subtitle = ggplot2::element_text(colour = "grey40"))

    g2 <- ggplot2::ggplot(pred_df,
                          ggplot2::aes(x = predit, y = residu)) +
      ggplot2::geom_point(colour = "#70AD47", alpha = 0.7, size = 2.5) +
      ggplot2::geom_hline(yintercept = 0,
                          colour = "firebrick", linetype = "dashed",
                          linewidth = 0.9) +
      ggplot2::labs(
        title = paste("Residus —", cible),
        x     = paste("Predit :", cible),
        y     = "Residu (Obs - Pred)"
      ) +
      ggplot2::theme_minimal(base_size = 12) +
      ggplot2::theme(plot.title = ggplot2::element_text(face = "bold"))

    graphs <- list(obs_pred = g1, residus = g2)
  }

  list(metriques = metriques, predictions = pred_df, graphiques = graphs)
}
