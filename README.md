
<!-- README.md is generated from README.Rmd. Edit README.Rmd, then run devtools::build_readme(). -->

# balancedsample <a href="https://jmgirard.github.io/balancedsample/"><img src="man/figures/logo.svg" align="right" height="138" alt="balancedsample website" /></a>

<!-- badges: start -->

[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![R-CMD-check](https://github.com/jmgirard/balancedsample/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/jmgirard/balancedsample/actions/workflows/R-CMD-check.yaml)
[![Codecov test
coverage](https://codecov.io/gh/jmgirard/balancedsample/graph/badge.svg)](https://app.codecov.io/gh/jmgirard/balancedsample)
<!-- badges: end -->

balancedsample makes training/testing splits and cross-validation folds
that are similar on several variables at once. The results are
[rsample](https://rsample.tidymodels.org) objects, so you can use them
with tune and the rest of tidymodels.

rsample can stratify on one variable. If you need folds that match on
age, income, and diagnosis together, rsample cannot do that. Folds that
differ by chance on such variables make performance estimates depend on
which folds were drawn (Moreno-Torres et al., 2012). Balanced folds give
steadier estimates. In simulations, they were also a little more
accurate than random folds for AUC in small samples, but no more
accurate than stratifying on the outcome alone, and about as accurate as
random folds for other metrics. This matters most in small data and for
rare levels.

balancedsample fills this gap with four methods:

| Method | What it does | Package |
|----|----|----|
| `"anticlust"` (default) | Anticlustering with the k-plus objective (`anticlust::fast_anticlustering()`), which matches the means and variances of the sets. | [anticlust](https://cran.r-project.org/package=anticlust) |
| `"twinning"` | Data twinning, which splits the data into sets with similar distributions. | [twinning](https://cran.r-project.org/package=twinning) |
| `"rerandomize"` | Draws random splits and keeps the first one with a small Mahalanobis imbalance (Morgan and Rubin, 2012). | none |
| `"interaction"` | Crosses quantile bins of all variables and stratifies at random. This is a baseline. | none |

twinning is a suggested package. If you select `method = "twinning"` and
it is not installed, balancedsample asks you to install it.

There are three functions: `balanced_initial_split()` for a
training/testing split, `balanced_initial_validation_split()` for a
training/validation/testing split, and `balanced_vfold_cv()` for v-fold
cross-validation, with or without repeats. All three take a `group`
column, which keeps all rows of a person, site, or other unit in the
same set, as rsample’s `group_*` functions do.

## Installation

Install the development version from GitHub:

``` r
# install.packages("pak")
pak::pak("jmgirard/balancedsample")
```

## Example

This example uses `sim_patients`, a simulated data set that comes with
the package. It has 300 patients with two skewed numeric variables
(`age` and `income`), a diagnosis with a rare level, three sites, and an
outcome.

``` r
library(balancedsample)

head(sim_patients)
#>         age    income diagnosis site  outcome
#> 1 45.416862 10059.820      none    A 4.869271
#> 2 17.715166 29593.157      none    B 4.029893
#> 3  7.956037 16209.254      none    A 3.903540
#> 4 23.639336  8132.757      none    C 5.043892
#> 5 45.003459 31997.909      none    C 4.053658
#> 6 56.925594 22235.349      mild    B 8.176950
```

`balanced_vfold_cv()` makes folds that are similar on the columns in
`balance`. Categorical columns in `exact` are stratified exactly: in
each fold, the count of each level combination is as close to its
proportional share as whole rows allow. The outcome goes in too, as it
would in `strata`: a numeric outcome in `balance`, as here, and a class
outcome in `exact`.

``` r
set.seed(2026)
folds <- balanced_vfold_cv(
  sim_patients,
  v = 5,
  balance = c(age, income, diagnosis, outcome),
  exact = site
)
folds
#> # 5-fold balanced cross-validation (anticlust), balancing age, income,
#> # diagnosis, outcome, stratified by site
#> # A tibble: 5 × 2
#>   splits           id   
#>   <list>           <chr>
#> 1 <split [240/60]> Fold1
#> 2 <split [240/60]> Fold2
#> 3 <split [240/60]> Fold3
#> 4 <split [240/60]> Fold4
#> 5 <split [240/60]> Fold5
```

`balance_check()` compares the held-out rows of each fold with the other
rows. The printed table gives the largest and the mean absolute
standardized mean difference (SMD) over the variables, the mean compared
with random sets of the same sizes (`vs chance`: about 1 for random
folds, less for balanced ones), how many variables are worse than 95% of
random sets, and the energy distance, which compares all the variables
at once. The function works with any rsample object, so you can compare
balanced folds with ordinary folds.

``` r
balance_check(folds)
#> # Balance check: 5 splits, 5 variables
#> # 0 of 5 splits have a variable with |SMD| above chance (95%),
#> # mean ratio to chance 0.075, mean energy distance 0.0363
#> 
#> id     max |SMD|  variable         mean |SMD|  vs chance  over chance  energy
#> Fold1     0.0367  site: B             0.01        0.0727          0/5  0.0387
#> Fold2     0.026   site: C             0.00949     0.0687          0/5  0.0318
#> Fold3     0.026   site: A             0.00883     0.0639          0/5  0.0342
#> Fold4     0.026   site: C             0.00854     0.0619          0/5  0.0363
#> Fold5     0.0373  diagnosis: mild     0.0149      0.108           0/5  0.0405
#> 
#> # summary() gives this table as a tibble, and tibble::as_tibble() gives all
#> # 100 rows.

random_folds <- rsample::vfold_cv(sim_patients, v = 5)
balance_check(random_folds, age, income, diagnosis, site, outcome)
#> # Balance check: 5 splits, 5 variables
#> # 2 of 5 splits have a variable with |SMD| above chance (95%),
#> # mean ratio to chance 1.19, mean energy distance 0.0911
#> 
#> id     max |SMD|  variable         mean |SMD|  vs chance  over chance  energy
#> Fold1      0.191  diagnosis: mild       0.1        0.745          0/5  0.064
#> Fold2      0.216  site: B               0.109      0.812          0/5  0.0783
#> Fold3      0.445  outcome               0.254      1.88           1/5  0.13
#> Fold4      0.163  diagnosis: none       0.097      0.721          0/5  0.0644
#> Fold5      0.353  age                   0.238      1.77           2/5  0.119
#> 
#> # summary() gives this table as a tibble, and tibble::as_tibble() gives all
#> # 100 rows.
```

The folds work with tune. Attach balancedsample with `library()` first,
because tune finds the function that made the folds by its name.

## Nested cross-validation

For nested cross-validation, use balanced folds at both levels of
`nestedtune::nested_resamples()`. The inner folds are made from each
outer analysis set, so they are balanced within it. Then tune with
`nested_tune_grid()` or another `nested_tune_*()` function. nestedtune
is in development; install it with `pak::pak("tidymodels/nestedtune")`.

``` r
library(balancedsample)
library(nestedtune)

nested <- nested_resamples(
  sim_patients,
  outside = balanced_vfold_cv(
    v = 5,
    balance = c(age, income, outcome),
    exact = site
  ),
  inside = balanced_vfold_cv(
    v = 5,
    balance = c(age, income, outcome),
    exact = site
  )
)
```

## Learn more

The [Get started
article](https://jmgirard.github.io/balancedsample/articles/balancedsample.html)
(`vignette("balancedsample")`) goes through a full modeling project: a
balanced training/testing split, balanced folds, tuning with tune, a
final fit, and nested cross-validation. It also shows how to choose the
columns for `balance` and `exact`, how to handle missing values and
repeated rows per person, and how to choose a method, with run times for
large data.

## Prior art

These functions in other packages solve similar problems, but their
output is not an rsample object, so they do not work with tidymodels
directly.

- `groupdata2::fold()` makes folds that balance one numeric variable,
  stratify one categorical variable, and keep groups together.
- `groupdata2::collapse_groups()` combines existing groups into fewer
  groups. It standardizes group size and each numeric and categorical
  variable, averages them into one score, and balances that score.
- `splitTools::multi_strata()` makes one stratification variable from
  several variables, by crossing them or by k-means clustering.

balancedsample instead balances each variable on its own, and the
default method matches variances as well as means. It can also make the
counts of several categorical variables exact.

## References

Moreno-Torres, J. G., Sáez, J. A., & Herrera, F. (2012). Study on the
impact of partition-induced dataset shift on k-fold cross-validation.
*IEEE Transactions on Neural Networks and Learning Systems, 23*(8),
1304-1312.

Morgan, K. L., & Rubin, D. B. (2012). Rerandomization to improve
covariate balance in experiments. *The Annals of Statistics, 40*(2),
1263-1282.

Papenberg, M. (2024). K-plus anticlustering: An improved k-means
criterion for maximizing between-group similarity. *British Journal of
Mathematical and Statistical Psychology, 77*(1), 80-102.

Papenberg, M., & Klau, G. W. (2021). Using anticlustering to partition
data sets into equivalent parts. *Psychological Methods, 26*(2),
161-174.

Vakayil, A., & Joseph, V. R. (2022). Data twinning. *Statistical
Analysis and Data Mining, 15*(5), 598-610.
