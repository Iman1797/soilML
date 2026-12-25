# soilML

> **Digital soil mapping with machine learning in R**
> Predicting soil properties (pH, organic matter, texture) with Random Forest

[![R](https://img.shields.io/badge/R-%3E%3D4.0-blue)](https://www.r-project.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)

## Overview

**soilML** is an R package for **Digital Soil Mapping (DSM)**. It provides a complete,
reproducible workflow to predict soil properties from field samples and
environmental covariates: data import, covariate extraction, preprocessing,
Random Forest training, evaluation, spatial prediction with uncertainty maps,
and automatic reporting.

> **Note on the data.** The example datasets shipped with the package
> (`sol_exemple`, `ml_dataset`) are **simulated**. They were generated with
> `data-raw/generate_data.R` to mimic plausible soil conditions in the Meknès
> plain (Morocco), based on values reported in the literature. They are meant to
> demonstrate the workflow, not to describe real soils. The functions themselves
> work with real field data and rasters.

### Predicted soil properties

| Property | Task | Description |
|---|---|---|
| **pH** | Regression | Soil pH (water, 1:2.5) |
| **Organic matter (MO)** | Regression | Organic matter content (%) |
| **Texture** | Classification | Soil texture class |

### Environmental covariates supported

| Covariate | Source |
|---|---|
| Elevation (DEM) | SRTM 90 m (NASA/USGS) |
| Slope | Derived from the DEM with `terra::terrain()` |
| NDVI | Sentinel-2 (ESA Copernicus) |
| Precipitation | WorldClim v2.1 |

## Installation

```r
# install.packages("remotes")
remotes::install_github("Iman1797/soilML")
```

## Quick start

```r
library(soilML)

# 1. Explore the example data
data(sol_exemple)
analyser_sol(sol_exemple, variables = c("pH", "MO"))
comparer_par_texture(sol_exemple, variable = "pH")

# 2. Preprocess (scaling, removal of correlated covariates, train/test split)
data(ml_dataset)
prep <- preprocess_data(ml_dataset, cible = "pH")

# 3. Train a Random Forest model
rf <- train_rf_model(prep, ntree = 500)

# 4. Evaluate on the test set (RMSE, R², MAE)
eval <- evaluate_model(rf, prep)
print(eval$metriques)

# 5. Variable importance
cmp <- compare_variables(rf, prep)
print(cmp$importance)

# 6. Spatial prediction and uncertainty (requires rasters)
# rasters  <- load_covariates(c(dem = "srtm.tif", ndvi = "ndvi.tif"))
# carte_pH <- predict_soil_map(rf, rasters, prep)
# unc_pH   <- calc_uncertainty(rf, rasters, prep)
# plot_soil_map(carte_pH, titre = "Predicted pH")

# 7. Automatic HTML report
# generate_report(eval, rf, prep, fichier_sortie = "soil_report.html")
```

## Main functions

| Function | Purpose |
|---|---|
| `import_soil_data()` | Import CSV/Excel field data, validate it, return an `sf` object |
| `load_covariates()` | Load and harmonise covariate rasters |
| `extract_covariates()` | Extract raster values at sampling points |
| `preprocess_data()` | Scaling, removal of highly correlated variables, train/test split |
| `train_rf_model()` | Train a Random Forest model |
| `evaluate_model()` | Compute RMSE, R², MAE and diagnostic plots |
| `predict_soil_map()` | Produce a continuous prediction map (GeoTIFF) |
| `calc_uncertainty()` | Uncertainty map (standard deviation across trees) |
| `plot_soil_map()` | Plot soil maps |
| `compare_variables()` | Variable importance and correlation matrix |
| `generate_report()` | Automatic HTML/PDF report |
| `analyser_sol()` | Descriptive statistics (CV, skewness, histograms) |
| `comparer_par_texture()` | Boxplots and Kruskal–Wallis test by texture class |

Function and argument names are in French, as the package was first written for a French-language course.

## Quality and reproducibility

- Unit tests with **testthat** (`tests/testthat/`)
- Continuous integration with **GitHub Actions**: `R CMD check` and test coverage
- A reproducible vignette (`vignettes/introduction.Rmd`)
- The data generation script is kept in `data-raw/`

## Context

Developed as part of the *Introduction to R* course (building an R package and
publishing it on GitHub) at the Institut Agronomique et Vétérinaire Hassan II, Rabat, Morocco.

## References

- Breiman, L. (2001). Random Forests. *Machine Learning*, 45(1), 5–32.
- McBratney, A.B., Mendonça Santos, M.L., Minasny, B. (2003). On digital soil mapping. *Geoderma*, 117(1–2), 3–52.
- Fick, S.E. & Hijmans, R.J. (2017). WorldClim 2: new 1-km spatial resolution climate surfaces. *International Journal of Climatology*, 37(12), 4302–4315.

## License

MIT © 2026 Imane Amamou. See [LICENSE](LICENSE).
