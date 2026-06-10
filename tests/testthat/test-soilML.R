library(testthat)

# Charger les donnees de test
data(sol_exemple,  package = "soilML")
data(ml_dataset,   package = "soilML")

# ===========================================================
#  Tests : import_soil_data
# ===========================================================

test_that("import_soil_data lit un CSV correctement", {
  tmp <- tempfile(fileext = ".csv")
  write.csv(sol_exemple, tmp, row.names = FALSE)

  res <- import_soil_data(tmp, verbose = FALSE)

  expect_type(res, "list")
  expect_named(res, c("spatial", "donnees"))
  expect_s3_class(res$donnees, "data.frame")
  expect_equal(nrow(res$donnees), nrow(sol_exemple))
  expect_true("pH" %in% names(res$donnees))
  expect_true("MO" %in% names(res$donnees))
})

test_that("import_soil_data produit un objet sf", {
  tmp <- tempfile(fileext = ".csv")
  write.csv(sol_exemple, tmp, row.names = FALSE)
  res <- import_soil_data(tmp, verbose = FALSE)
  expect_s3_class(res$spatial, "sf")
})

test_that("import_soil_data erreur sur format non supporte", {
  tmp <- tempfile(fileext = ".json")
  writeLines('{"x":1}', tmp)
  expect_error(import_soil_data(tmp, verbose = FALSE), "non supporte")
})

test_that("import_soil_data erreur si fichier absent", {
  expect_error(import_soil_data("fichier_inexistant.csv"),
               "introuvable")
})

test_that("import_soil_data erreur si colonne longitude manquante", {
  tmp <- tempfile(fileext = ".csv")
  df  <- data.frame(x = 1:5, y = 1:5, pH = runif(5))
  write.csv(df, tmp, row.names = FALSE)
  expect_error(import_soil_data(tmp, verbose = FALSE), "longitude")
})


# ===========================================================
#  Tests : preprocess_data
# ===========================================================

test_that("preprocess_data retourne la structure correcte", {
  prep <- preprocess_data(ml_dataset, cible = "pH", verbose = FALSE)

  expect_type(prep, "list")
  expect_named(prep, c("train", "test", "predicteurs", "cible",
                       "params_norm", "supprimes_cor"))
  expect_equal(prep$cible, "pH")
  expect_true(nrow(prep$train) > nrow(prep$test))
  expect_true("pH" %in% names(prep$train))
})

test_that("preprocess_data : somme train + test = total", {
  prep <- preprocess_data(ml_dataset, cible = "MO",
                          ratio_train = 0.8, verbose = FALSE)
  n_total <- nrow(ml_dataset[!is.na(ml_dataset$MO), ])
  expect_equal(nrow(prep$train) + nrow(prep$test), n_total)
})

test_that("preprocess_data erreur si cible inconnue", {
  expect_error(
    preprocess_data(ml_dataset, cible = "variable_inconnue", verbose = FALSE),
    "absente"
  )
})

test_that("preprocess_data : params_norm contient moyenne et ecart_type", {
  prep <- preprocess_data(ml_dataset, cible = "pH",
                          normaliser = TRUE, verbose = FALSE)
  expect_named(prep$params_norm, c("moyenne", "ecart_type"))
  expect_true(all(prep$predicteurs %in% names(prep$params_norm$moyenne)))
})

test_that("preprocess_data : sans normalisation, params_norm est NULL", {
  prep <- preprocess_data(ml_dataset, cible = "pH",
                          normaliser = FALSE, verbose = FALSE)
  expect_null(prep$params_norm)
})


# ===========================================================
#  Tests : train_rf_model
# ===========================================================

test_that("train_rf_model retourne modele et importance", {
  prep <- preprocess_data(ml_dataset, cible = "pH", verbose = FALSE)
  rf   <- train_rf_model(prep, ntree = 50, verbose = FALSE)

  expect_type(rf, "list")
  expect_named(rf, c("modele", "importance", "metriques_oob", "parametres"))
  expect_s3_class(rf$modele, "randomForest")
  expect_true(nrow(rf$importance) > 0)
  expect_true("OOB_RMSE" %in% names(rf$metriques_oob))
  expect_true("OOB_R2"   %in% names(rf$metriques_oob))
})

test_that("train_rf_model : OOB_R2 <= 1", {
  prep <- preprocess_data(ml_dataset, cible = "pH", verbose = FALSE)
  rf   <- train_rf_model(prep, ntree = 50, verbose = FALSE)
  expect_lte(rf$metriques_oob["OOB_R2"], 1)
})

test_that("train_rf_model : importance triee par ordre decroissant", {
  prep <- preprocess_data(ml_dataset, cible = "pH", verbose = FALSE)
  rf   <- train_rf_model(prep, ntree = 50, verbose = FALSE)
  imp  <- rf$importance$IncMSE
  expect_true(all(diff(imp) <= 0))
})

test_that("train_rf_model fonctionne pour MO", {
  prep <- preprocess_data(ml_dataset, cible = "MO", verbose = FALSE)
  rf   <- train_rf_model(prep, ntree = 50, verbose = FALSE)
  expect_s3_class(rf$modele, "randomForest")
  expect_true(rf$metriques_oob["OOB_RMSE"] >= 0)
})


# ===========================================================
#  Tests : evaluate_model
# ===========================================================

test_that("evaluate_model retourne metriques, predictions, graphiques", {
  prep <- preprocess_data(ml_dataset, cible = "pH", verbose = FALSE)
  rf   <- train_rf_model(prep, ntree = 50, verbose = FALSE)
  ev   <- evaluate_model(rf, prep, graphiques = FALSE, verbose = FALSE)

  expect_type(ev, "list")
  expect_named(ev, c("metriques", "predictions", "graphiques"))
  expect_true(all(c("RMSE", "MAE", "R2", "Biais") %in% ev$metriques$metrique))
  expect_true(all(c("observe", "predit", "residu") %in% names(ev$predictions)))
})

test_that("evaluate_model : RMSE >= 0", {
  prep <- preprocess_data(ml_dataset, cible = "pH", verbose = FALSE)
  rf   <- train_rf_model(prep, ntree = 50, verbose = FALSE)
  ev   <- evaluate_model(rf, prep, graphiques = FALSE, verbose = FALSE)
  rmse <- ev$metriques$valeur[ev$metriques$metrique == "RMSE"]
  expect_gte(rmse, 0)
})

test_that("evaluate_model : nombre de predictions = lignes de test", {
  prep <- preprocess_data(ml_dataset, cible = "pH", verbose = FALSE)
  rf   <- train_rf_model(prep, ntree = 50, verbose = FALSE)
  ev   <- evaluate_model(rf, prep, graphiques = FALSE, verbose = FALSE)
  expect_equal(nrow(ev$predictions), nrow(prep$test))
})

test_that("evaluate_model produit des graphiques ggplot", {
  prep <- preprocess_data(ml_dataset, cible = "pH", verbose = FALSE)
  rf   <- train_rf_model(prep, ntree = 50, verbose = FALSE)
  ev   <- evaluate_model(rf, prep, graphiques = TRUE, verbose = FALSE)
  expect_s3_class(ev$graphiques$obs_pred, "ggplot")
  expect_s3_class(ev$graphiques$residus, "ggplot")
})


# ===========================================================
#  Tests : analyser_sol (fonctionnalite supplementaire)
# ===========================================================

test_that("analyser_sol retourne stats et graphiques", {
  res <- analyser_sol(sol_exemple,
                      variables  = c("pH", "MO"),
                      graphiques = TRUE,
                      verbose    = FALSE)
  expect_type(res, "list")
  expect_named(res, c("stats", "graphiques"))
  expect_true(all(c("pH", "MO") %in% res$stats$variable))
  expect_s3_class(res$graphiques[["pH"]], "ggplot")
})

test_that("analyser_sol : stats contient les bonnes colonnes", {
  res <- analyser_sol(ml_dataset,
                      variables = c("pH"),
                      verbose   = FALSE)
  cols_attendues <- c("variable", "n", "na", "min", "max",
                      "moyenne", "mediane", "sd", "cv_pct", "skewness")
  expect_true(all(cols_attendues %in% names(res$stats)))
})


# ===========================================================
#  Tests : comparer_par_texture (fonctionnalite supplementaire)
# ===========================================================

test_that("comparer_par_texture produit un ggplot", {
  p <- comparer_par_texture(sol_exemple, variable = "pH")
  expect_s3_class(p, "ggplot")
})

test_that("comparer_par_texture fonctionne pour MO", {
  p <- comparer_par_texture(sol_exemple, variable = "MO")
  expect_s3_class(p, "ggplot")
})

test_that("comparer_par_texture erreur si variable absente", {
  expect_error(
    comparer_par_texture(sol_exemple, variable = "inexistant"),
    "absente"
  )
})


# ===========================================================
#  Tests : compare_variables
# ===========================================================

test_that("compare_variables retourne deux ggplots", {
  prep <- preprocess_data(ml_dataset, cible = "pH", verbose = FALSE)
  rf   <- train_rf_model(prep, ntree = 50, verbose = FALSE)
  cmp  <- compare_variables(rf, prep, verbose = FALSE)

  expect_named(cmp, c("importance", "correlation"))
  expect_s3_class(cmp$importance,   "ggplot")
  expect_s3_class(cmp$correlation,  "ggplot")
})
