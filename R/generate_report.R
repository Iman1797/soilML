#' Generer un rapport HTML automatique de l'analyse soilML
#'
#' @description
#' Produit un rapport R Markdown auto-contenu (HTML ou PDF) qui resume
#' l'ensemble du workflow de cartographie numerique des sols :
#' description des donnees, performances du modele, importance des variables,
#' cartes predictives et incertitude.
#'
#' @param eval_res Objet retourne par [evaluate_model()].
#' @param rf_res Objet retourne par [train_rf_model()].
#' @param prep Objet retourne par [preprocess_data()].
#' @param fichier_sortie Chemin du rapport genere. Par defaut :
#'   `"rapport_soilML.html"`.
#' @param format_sortie `"html_document"` (defaut) ou `"pdf_document"`.
#' @param titre Titre du rapport.
#' @param auteur Nom de l'auteur affiche dans le rapport.
#' @param verbose Logique ; afficher la progression. Par defaut : `TRUE`.
#'
#' @return Chemin vers le rapport genere (invisible).
#'
#' @examples
#' \dontrun{
#' data(ml_dataset)
#' prep     <- preprocess_data(ml_dataset, cible = "pH", verbose = FALSE)
#' rf       <- train_rf_model(prep, ntree = 300, verbose = FALSE)
#' eval_res <- evaluate_model(rf, prep, verbose = FALSE)
#' generate_report(eval_res, rf, prep,
#'                 fichier_sortie = "rapport_pH.html",
#'                 auteur = "Votre Nom")
#' }
#'
#' @seealso [evaluate_model()], [compare_variables()]
#'
#' @export
generate_report <- function(eval_res,
                            rf_res,
                            prep,
                            fichier_sortie = "rapport_soilML.html",
                            format_sortie  = "html_document",
                            titre          = "soilML - Rapport de Cartographie Numerique des Sols",
                            auteur         = "soilML",
                            verbose        = TRUE) {

  if (!requireNamespace("rmarkdown", quietly = TRUE)) {
    stop("Le package 'rmarkdown' est requis. Installez-le avec install.packages('rmarkdown')")
  }

  cible   <- prep$cible
  metrics <- eval_res$metriques
  imp_df  <- utils::head(rf_res$importance, 10)

  # Construire le tableau metriques en Markdown
  lignes_met <- paste(
    sprintf("| %s | %.4f |", metrics$metrique, metrics$valeur),
    collapse = "\n"
  )

  # Tableau importance
  col_imp  <- if ("IncMSE" %in% names(imp_df)) "IncMSE" else "MeanDecreaseAccuracy"
  lignes_imp <- paste(
    sprintf("| %s | %.4f |", imp_df$variable, imp_df[[col_imp]]),
    collapse = "\n"
  )

  contenu_rmd <- sprintf(
'---
title: "%s"
author: "%s"
date: "`r Sys.Date()`"
output:
  %s:
    toc: true
    toc_float: true
    theme: flatly
    highlight: tango
    number_sections: true
---

```{r setup, include=FALSE}
knitr::opts_chunk$set(echo=FALSE, warning=FALSE, message=FALSE,
                      fig.align="center", fig.width=7, fig.height=5)
library(ggplot2)
```

# Resume de l\'analyse

Ce rapport presente les resultats de la cartographie numerique des sols
avec le package **soilML**. Un modele Random Forest a ete entraine pour
predire **%s** a partir de covariables environnementales.

---

# Description des donnees

| Parametre | Valeur |
|-----------|--------|
| Variable cible | %s |
| Observations (train) | %d |
| Observations (test) | %d |
| Predicteurs | %s |

---

# Performances du modele

| Metrique | Valeur |
|----------|--------|
%s

---

# Importance des variables (Top 10)

| Variable | %s |
|----------|----|
%s

---

# Graphiques de validation

```{r obs-pred}
pred_df <- eval_res$predictions
r2_val   <- eval_res$metriques$valeur[eval_res$metriques$metrique == "R2"]
rmse_val <- eval_res$metriques$valeur[eval_res$metriques$metrique == "RMSE"]
ggplot(pred_df, aes(x=observe, y=predit)) +
  geom_point(colour="#2E75B6", alpha=0.7, size=2.5) +
  geom_abline(slope=1, intercept=0, colour="firebrick", linetype="dashed") +
  labs(title=paste("Observe vs Predit -", cible),
       subtitle=sprintf("R2 = %%.3f  |  RMSE = %%.3f", r2_val, rmse_val),
       x=paste("Observe:", cible), y=paste("Predit:", cible)) +
  theme_minimal(base_size=12)
```

```{r residus}
ggplot(pred_df, aes(x=predit, y=residu)) +
  geom_point(colour="#70AD47", alpha=0.7, size=2.5) +
  geom_hline(yintercept=0, colour="firebrick", linetype="dashed") +
  labs(title="Analyse des residus",
       x=paste("Predit:", cible), y="Residu (Obs - Pred)") +
  theme_minimal(base_size=12)
```

---

# Importance des variables

```{r importance}
imp_df <- rf_res$importance
col_imp <- if ("IncMSE" %%in%% names(imp_df)) "IncMSE" else "MeanDecreaseAccuracy"
imp_top <- head(imp_df, 10)
imp_top$variable <- factor(imp_top$variable, levels=rev(imp_top$variable))
ggplot(imp_top, aes(x=variable, y=.data[[col_imp]], fill=.data[[col_imp]])) +
  geom_bar(stat="identity", width=0.7) +
  coord_flip() +
  scale_fill_viridis_c(option="plasma", direction=-1) +
  labs(title="Importance des variables", x=NULL) +
  theme_minimal() + theme(legend.position="none")
```

---

*Genere avec [soilML](https://github.com/votre-username/soilML)*
',
    titre, auteur, format_sortie,
    cible,
    cible,
    nrow(prep$train), nrow(prep$test),
    paste(prep$predicteurs, collapse = ", "),
    lignes_met,
    col_imp, lignes_imp
  )

  tmp_rmd <- tempfile(fileext = ".Rmd")
  writeLines(contenu_rmd, tmp_rmd)

  tryCatch({
    rmarkdown::render(
      input         = tmp_rmd,
      output_format = format_sortie,
      output_file   = normalizePath(fichier_sortie, mustWork = FALSE),
      envir         = list(eval_res = eval_res,
                           rf_res   = rf_res,
                           prep     = prep,
                           cible    = cible),
      quiet         = !verbose
    )
    if (verbose) message(sprintf("  Rapport genere : %s", fichier_sortie))
  }, error = function(e) {
    warning(sprintf("Erreur lors de la generation du rapport : %s",
                    conditionMessage(e)))
  })

  invisible(fichier_sortie)
}
