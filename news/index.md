# Changelog

## balancedsample 0.1.0

- First CRAN release.

- [`balanced_vfold_cv()`](https://jmgirard.github.io/balancedsample/reference/balanced_vfold_cv.md),
  [`balanced_initial_split()`](https://jmgirard.github.io/balancedsample/reference/balanced_initial_split.md),
  and
  [`balanced_initial_validation_split()`](https://jmgirard.github.io/balancedsample/reference/balanced_initial_validation_split.md)
  make v-fold cross-validation folds, training/testing splits, and
  training/validation/testing splits that are balanced on several
  variables at once. The three sets of a three-way split are balanced in
  one pass. Columns in `exact` are stratified exactly: each combination
  of their levels is a stratum, and its count in each set is its share
  of that set’s actual size, rounded up or down. `group` keeps the rows
  of a group in the same set; then the proportions and the exact counts
  are numbers of groups, and `exact` columns must be constant within
  each group. If any `exact` stratum is missing from at least one set,
  you get a warning; with a class outcome in `exact`, that means some
  sets have no rows of a class. `balance` takes numeric, logical,
  character, factor, `Date`, `POSIXct`, and `difftime` columns. Printed
  splits and folds show the method and the columns.

- By default, the selected columns must not have missing values. With
  `na = "include"`, rows with missing values in `balance` and `exact`
  columns stay in, and the split also balances which values are missing.
  A numeric column gets the mean of its observed values plus a 0/1
  column of which values are missing, and in a categorical or `exact`
  column a missing value is one more level. The split’s data keep their
  missing values. `group` must not have missing values either way. Inner
  calibration splits made by tune use the same `na`.

- Four balancing methods: `"anticlust"` (k-plus anticlustering, the
  default), `"twinning"` (data twinning; needs the twinning package),
  `"rerandomize"` (rerandomization on the Mahalanobis imbalance), and
  `"interaction"` (random stratification on crossed quantile bins, as a
  baseline).
  [`?balanced_vfold_cv`](https://jmgirard.github.io/balancedsample/reference/balanced_vfold_cv.md)
  describes each one and its options.

- With `method = "twinning"`, only some proportions are allowed (for
  example, `2 / 3` but not `0.67`), and small strata are split at
  random, with a warning that says how many rows were. Without `group`,
  twinning also warns when rows are exact copies of each other on the
  `balance` columns, since it would send the copies to different sets.
  See
  [`?balanced_initial_split`](https://jmgirard.github.io/balancedsample/reference/balanced_initial_split.md)
  and
  [`?balanced_initial_validation_split`](https://jmgirard.github.io/balancedsample/reference/balanced_initial_validation_split.md).

- With `method = "interaction"`, you get a warning when more than half
  of the rows are in pooled cells, because the split is then close to
  random on the `balance` columns.

- [`balance_check()`](https://jmgirard.github.io/balancedsample/reference/balance_check.md)
  reports standardized mean differences and the energy distance of
  balanced splits and of rsample’s own splits and resamples. For objects
  that don’t store `balance` or `exact` columns, such as those from
  [`rsample::vfold_cv()`](https://rsample.tidymodels.org/reference/vfold_cv.html),
  name the columns to check. A three-way split is checked as the
  validation set and the testing set, each against the training set.
  With `variance_ratio = TRUE`, it also reports the variance ratio of
  each numeric variable. A variable with missing values also gets the
  SMD of its share missing, with `level` `"(missing)"`, and the energy
  distance uses all rows, with missing values encoded as with
  `na = "include"`. Printing the result shows a short table: the SMDs of
  one split, one row per split for up to 10 splits, or one row per
  variable for more. [`summary()`](https://rdrr.io/r/base/summary.html)
  gives one row per split, with its largest absolute SMD and the
  variable it belongs to, the mean over the variables of their largest
  absolute SMD, the number of variables over the cut-off described
  below, and its energy distance. `summary(by = "variable")` gives one
  row per variable across the splits.
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  plots the result with ggplot2.

- [`balance_check()`](https://jmgirard.github.io/balancedsample/reference/balance_check.md)
  also shows how random sets of the same sizes from the same data would
  look. For each split, it deals the rows (or, with `group`, whole
  groups) out at random into two sets of the same sizes, `chance` times
  (100 by default; `chance = 0` leaves this out), and adds rows with the
  mean (`"chance_mean"`) and the 95th percentile (`"chance_q95"`) of
  each variable’s largest absolute SMD.
  [`summary()`](https://rdrr.io/r/base/summary.html) adds
  `chance_mean_abs_smd` and `ratio_to_chance`, the split’s mean absolute
  SMD divided by it: random folds give about 1 and balanced folds less.
  By default, `n_over` now counts the variables above their own
  `"chance_q95"`; a numeric `threshold` gives the old count, and without
  chance rows the cut-off is 0.1. The fixed 0.1 rule flagged nearly all
  random folds of small or moderate size, because chance alone exceeds
  it. Printing shows the ratio and labels the count by its cut-off, and
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws each variable’s chance band instead of lines at -0.1 and 0.1.
  The vignette no longer says that
  [`balance_check()`](https://jmgirard.github.io/balancedsample/reference/balance_check.md)
  shows how much there is to gain: whether balancing pays depends mostly
  on how small the sets are and how few events each has.

- Balanced folds work with
  [`tune::fit_resamples()`](https://tune.tidymodels.org/reference/fit_resamples.html)
  and
  [`tune::tune_grid()`](https://tune.tidymodels.org/reference/tune_grid.html),
  and balanced splits with
  [`tune::last_fit()`](https://tune.tidymodels.org/reference/last_fit.html).
  To tune on the validation set of a balanced three-way split, pass it
  to
  [`rsample::validation_set()`](https://rsample.tidymodels.org/reference/validation_set.html)
  first. To tune on balanced folds, attach balancedsample with
  [`library()`](https://rdrr.io/r/base/library.html): rsample finds the
  function that made the folds by its name
  ([tidymodels/rsample#619](https://github.com/tidymodels/rsample/issues/619)).

- With tune 2.0.0 or later, a postprocessor that must be trained (for
  example, a tailor calibration) needs an inner split of the analysis
  set.

  - For balanced folds and a balanced training/testing split, the inner
    split uses the outer split’s method and columns. If it can’t be made
    (for example, if there are too few rows or groups), you get a
    warning and an empty calibration set, as in rsample.
  - Through
    [`rsample::validation_set()`](https://rsample.tidymodels.org/reference/validation_set.html),
    rsample makes the inner split at random, so it is not balanced and
    can split groups
    ([tidymodels/rsample#620](https://github.com/tidymodels/rsample/issues/620)).
  - [`tune::last_fit()`](https://tune.tidymodels.org/reference/last_fit.html)
    can’t train such a postprocessor on any three-way split
    ([tidymodels/tune#1213](https://github.com/tidymodels/tune/issues/1213)).

- `sim_patients` is a simulated data set of 300 patients with skewed age
  and income, a diagnosis with a rare level, three sites, and an
  outcome. The README, the Get started article, and the examples use it.
