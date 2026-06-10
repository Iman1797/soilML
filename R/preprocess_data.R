#' Pretraitement des donnees pour l'apprentissage automatique
#'
#' @description
#' Realise les etapes standard de preparation avant l'entrainement du modele :
#' \enumerate{
#'   \item Suppression des lignes avec valeurs manquantes dans la cible
#'   \item Elimination des covariables trop correlees (correlation de Pearson)
#'   \item Normalisation z-score des predicteurs numeriques
#'   \item Division aleatoire en jeux d'entrainement et de test
#' }
#'
#' @param donnees `data.frame` produit par [extract_covariates()] ou
#'   directement le dataset `ml_dataset` inclus dans le package.
#' @param cible Variable a predire : `"pH"`, `"MO"`, ou `"texture"`.
#' @param cols_cov Vecteur character des colonnes covariables a utiliser
#'   comme predicteurs. Si `NULL` (defaut), toutes les colonnes numeriques
#'   sauf la cible, latitude et longitude sont utilisees.
#' @param ratio_train Proportion des observations allouees a l'entrainement.
#'   Par defaut : `0.8` (80% train, 20% test).
#' @param normaliser Logique ; si `TRUE`, applique la normalisation z-score
#'   (centrage-reduction) aux predicteurs. Par defaut : `TRUE`.
#' @param seuil_cor Seuil de correlation de Pearson au-dela duquel un
#'   predicteur est supprime. Mettre `1` pour desactiver. Par defaut : `0.95`.
#' @param graine Graine aleatoire pour la reproductibilite. Par defaut : `42`.
#' @param verbose Logique ; afficher un resume. Par defaut : `TRUE`.
#'
#' @return Une liste avec les elements :
#'   \describe{
#'     \item{`train`}{`data.frame` d'entrainement (predicteurs + cible).}
#'     \item{`test`}{`data.frame` de test (predicteurs + cible).}
#'     \item{`predicteurs`}{Vecteur des noms de predicteurs utilises.}
#'     \item{`cible`}{Nom de la variable cible.}
#'     \item{`params_norm`}{Parametres de normalisation (`moyenne`, `ecart_type`)
#'       pour appliquer la meme transformation a de nouvelles donnees.}
#'     \item{`supprimes_cor`}{Predicteurs supprimes pour correlation elevee.}
#'   }
#'
#' @examples
#' data(ml_dataset)
#'
#' # Pretraitement pour predire le pH
#' prep <- preprocess_data(ml_dataset, cible = "pH")
#' cat("Entrainement :", nrow(prep$train), "obs\n")
#' cat("Test         :", nrow(prep$test),  "obs\n")
#' cat("Predicteurs  :", paste(prep$predicteurs, collapse = ", "), "\n")
#'
#' @seealso [train_rf_model()], [evaluate_model()]
#'
#' @export
preprocess_data <- function(donnees,
                            cible       = "pH",
                            cols_cov    = NULL,
                            ratio_train = 0.8,
                            normaliser  = TRUE,
                            seuil_cor   = 0.95,
                            graine      = 42,
                            verbose     = TRUE) {

  if (!cible %in% names(donnees)) {
    stop(sprintf("Variable cible '%s' absente des donnees.", cible))
  }

  # Exclure colonnes non-predicteurs
  a_exclure <- c(cible, "latitude", "longitude", "lat", "lon",
                 "id", "ID", "site", "date", "texture", "id")
  if (is.null(cols_cov)) {
    cols_cov <- setdiff(
      names(donnees)[sapply(donnees, is.numeric)],
      a_exclure
    )
  }

  df <- donnees[, c(cols_cov, cible), drop = FALSE]

  # Supprimer lignes NA dans la cible
  df <- df[!is.na(df[[cible]]), ]

  # Supprimer predicteurs tres correles
  supprimes_cor <- character(0)
  if (seuil_cor < 1 && length(cols_cov) > 1) {
    mat_cor <- abs(stats::cor(df[, cols_cov], use = "pairwise.complete.obs"))
    mat_cor[lower.tri(mat_cor, diag = TRUE)] <- 0
    a_sup <- which(mat_cor > seuil_cor, arr.ind = TRUE)
    if (nrow(a_sup) > 0) {
      supprimes_cor <- unique(colnames(mat_cor)[a_sup[, 2]])
      cols_cov <- setdiff(cols_cov, supprimes_cor)
      df <- df[, c(cols_cov, cible), drop = FALSE]
    }
  }

  # Normalisation z-score
  params_norm <- NULL
  if (normaliser) {
    moyennes  <- colMeans(df[, cols_cov, drop = FALSE], na.rm = TRUE)
    ecarts    <- apply(df[, cols_cov, drop = FALSE], 2, stats::sd, na.rm = TRUE)
    ecarts[ecarts == 0] <- 1
    df[, cols_cov] <- scale(df[, cols_cov],
                            center = moyennes,
                            scale  = ecarts)
    params_norm <- list(moyenne = moyennes, ecart_type = ecarts)
  }

  # Division train / test
  set.seed(graine)
  n         <- nrow(df)
  idx_train <- sample(seq_len(n), size = floor(ratio_train * n))
  train     <- df[ idx_train, ]
  test      <- df[-idx_train, ]

  if (verbose) {
    message("=== soilML :: preprocess_data() ===")
    message(sprintf("  Cible       : %s", cible))
    message(sprintf("  Predicteurs : %s", paste(cols_cov, collapse = ", ")))
    if (length(supprimes_cor) > 0) {
      message(sprintf("  Supprimes (cor > %.2f) : %s",
                      seuil_cor, paste(supprimes_cor, collapse = ", ")))
    }
    message(sprintf("  Normalisation : %s", ifelse(normaliser, "oui", "non")))
    message(sprintf("  Train / Test  : %d / %d (ratio %.0f%%)",
                    nrow(train), nrow(test), ratio_train * 100))
  }

  list(
    train        = train,
    test         = test,
    predicteurs  = cols_cov,
    cible        = cible,
    params_norm  = params_norm,
    supprimes_cor = supprimes_cor
  )
}
