#' Entrainer un modele Random Forest pour la prediction des proprietes du sol
#'
#' @description
#' Entraine un modele **Random Forest** (regression ou classification) en
#' utilisant le jeu d'entrainement produit par [preprocess_data()].
#' Retourne le modele entraine, les importances des variables et les metriques
#' OOB (Out-Of-Bag).
#'
#' Le Random Forest construit `ntree` arbres de decision sur des sous-echantillons
#' bootstrap. Chaque arbre utilise `mtry` variables tirees aleatoirement a
#' chaque noeud, ce qui reduit la correlation entre les arbres et ameliore
#' la generalisation.
#'
#' @param prep Objet retourne par [preprocess_data()] contenant `train`,
#'   `test`, `predicteurs` et `cible`.
#' @param ntree Nombre d'arbres a construire. Plus il y en a, meilleur est
#'   le modele (mais plus lent). Par defaut : `500`.
#' @param mtry Nombre de variables candidates a chaque noeud. Si `NULL`
#'   (defaut), utilise `floor(p/3)` pour la regression et `floor(sqrt(p))`
#'   pour la classification.
#' @param type `"regression"` (defaut) pour pH et MO, ou `"classification"`
#'   pour la texture.
#' @param importance Logique ; calculer l'importance des variables par
#'   permutation. Par defaut : `TRUE`.
#' @param graine Graine aleatoire pour la reproductibilite. Par defaut : `42`.
#' @param verbose Logique ; afficher un resume. Par defaut : `TRUE`.
#'
#' @return Une liste avec :
#'   \describe{
#'     \item{`modele`}{Le modele `randomForest` entraine.}
#'     \item{`importance`}{`data.frame` des importances des variables (trie
#'       par ordre decroissant).}
#'     \item{`metriques_oob`}{Vecteur nomme : OOB_RMSE et OOB_R2 (regression)
#'       ou OOB_Precision (classification).}
#'     \item{`parametres`}{Liste des parametres utilises (pour reproductibilite).}
#'   }
#'
#' @examples
#' data(ml_dataset)
#' prep <- preprocess_data(ml_dataset, cible = "pH", verbose = FALSE)
#'
#' # Entrainer le modele (ntree reduit pour l'exemple)
#' rf <- train_rf_model(prep, ntree = 100)
#' print(rf$metriques_oob)
#' print(head(rf$importance))
#'
#' @seealso [preprocess_data()], [evaluate_model()]
#'
#' @references
#' Breiman, L. (2001). Random Forests. *Machine Learning*, 45(1), 5-32.
#'
#' @export
train_rf_model <- function(prep,
                           ntree      = 500,
                           mtry       = NULL,
                           type       = "regression",
                           importance = TRUE,
                           graine     = 42,
                           verbose    = TRUE) {

  train      <- prep$train
  predicteurs <- prep$predicteurs
  cible      <- prep$cible

  if (!cible %in% names(train)) {
    stop(sprintf("Variable cible '%s' absente du jeu d'entrainement.", cible))
  }

  x_train <- train[, predicteurs, drop = FALSE]
  y_train <- train[[cible]]

  if (type == "classification") {
    y_train <- as.factor(y_train)
  }

  p <- length(predicteurs)
  if (is.null(mtry)) {
    mtry <- if (type == "classification") floor(sqrt(p)) else max(1, floor(p / 3))
  }

  set.seed(graine)
  modele_rf <- randomForest::randomForest(
    x          = x_train,
    y          = y_train,
    ntree      = ntree,
    mtry       = mtry,
    importance = importance
  )

  # Importance des variables
  mat_imp <- randomForest::importance(modele_rf)

  if (type == "regression") {
    imp_df <- data.frame(
      variable         = rownames(mat_imp),
      IncMSE           = mat_imp[, "%IncMSE"],
      IncNodePurity    = mat_imp[, "IncNodePurity"],
      stringsAsFactors = FALSE
    )
    imp_df <- imp_df[order(imp_df$IncMSE, decreasing = TRUE), ]
    rownames(imp_df) <- NULL

    oob_rmse <- sqrt(modele_rf$mse[ntree])
    oob_r2   <- modele_rf$rsq[ntree]
    metriques_oob <- c(OOB_RMSE = round(oob_rmse, 4),
                       OOB_R2   = round(oob_r2, 4))
  } else {
    imp_df <- data.frame(
      variable             = rownames(mat_imp),
      MeanDecreaseAccuracy = mat_imp[, "MeanDecreaseAccuracy"],
      MeanDecreaseGini     = mat_imp[, "MeanDecreaseGini"],
      stringsAsFactors = FALSE
    )
    imp_df <- imp_df[order(imp_df$MeanDecreaseAccuracy, decreasing = TRUE), ]
    rownames(imp_df) <- NULL
    oob_prec <- 1 - modele_rf$err.rate[ntree, "OOB"]
    metriques_oob <- c(OOB_Precision = round(oob_prec, 4))
  }

  if (verbose) {
    message("=== soilML :: train_rf_model() ===")
    message(sprintf("  Cible       : %s  (%s)", cible, type))
    message(sprintf("  ntree       : %d   |  mtry : %d", ntree, mtry))
    message(sprintf("  Obs train   : %d   |  predicteurs : %d", nrow(x_train), p))
    for (nm in names(metriques_oob)) {
      message(sprintf("  %-25s : %.4f", nm, metriques_oob[nm]))
    }
    message("  Top variables importantes :")
    top_col <- if (type == "regression") "IncMSE" else "MeanDecreaseAccuracy"
    for (i in seq_len(min(3, nrow(imp_df)))) {
      message(sprintf("    %d. %s (%.3f)", i, imp_df$variable[i],
                      imp_df[[top_col]][i]))
    }
  }

  list(
    modele        = modele_rf,
    importance    = imp_df,
    metriques_oob = metriques_oob,
    parametres    = list(ntree = ntree, mtry = mtry,
                         type = type, graine = graine)
  )
}
