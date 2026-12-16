test_that("one exact stratum missing from a set is enough to warn", {
  # 5 events in 100 rows: some of the 10 folds must have no event, which is
  # one of two strata. The old rule warned only when most strata were short.
  d <- data.frame(x = stats::rnorm(100), y = rep(c("yes", "no"), c(5, 95)))
  set.seed(1)
  expect_warning(
    balanced_vfold_cv(d, v = 10, balance = x, exact = y),
    "1 of 2 `exact` strata",
    class = "balancedsample_sparse_strata"
  )
  # With 10 events, every fold gets one.
  d$y <- rep(c("yes", "no"), c(10, 90))
  set.seed(1)
  expect_no_warning(balanced_vfold_cv(d, v = 10, balance = x, exact = y))
})

test_that("twinning says how many rows it placed at random", {
  skip_if_not_installed("twinning")
  # 10 folds need 20 rows per stratum; the 15-row stratum is placed at random.
  d <- data.frame(
    x = stats::rnorm(200),
    s = rep(c("a", "b"), c(185, 15))
  )
  set.seed(1)
  expect_warning(
    balanced_vfold_cv(d, v = 10, balance = x, exact = s, method = "twinning"),
    "placed 15 of 200 rows at random",
    class = "balancedsample_twinning_random"
  )
  d$s <- rep(c("a", "b"), c(150, 50))
  set.seed(1)
  expect_no_warning(
    balanced_vfold_cv(d, v = 10, balance = x, exact = s, method = "twinning")
  )
})

test_that("twinning counts groups, not rows, with group", {
  skip_if_not_installed("twinning")
  d <- sim_data()
  set.seed(1)
  # 40 groups in 2 sites, so 20 groups per site and 5 folds need 10.
  expect_no_warning(balanced_vfold_cv(
    d,
    v = 5,
    balance = x1,
    exact = site,
    group = id,
    method = "twinning"
  ))
  set.seed(1)
  expect_warning(
    balanced_vfold_cv(
      d,
      v = 10,
      balance = x1,
      exact = site,
      group = id,
      method = "twinning"
    ),
    "groups at random",
    class = "balancedsample_twinning_random"
  )
})

test_that("interaction warns when most rows are pooled", {
  d <- sim_data()
  set.seed(1)
  # 4 bins of 3 columns give 64 cells for 200 rows, all under 20 rows.
  expect_warning(
    balanced_vfold_cv(
      d,
      v = 5,
      balance = c(x1, x2, x3),
      method = "interaction"
    ),
    "200 of 200 rows",
    class = "balancedsample_pooled_cells"
  )
  # 2 bins of one column give 2 cells of 100 rows.
  set.seed(1)
  expect_no_warning(balanced_vfold_cv(
    d,
    v = 5,
    balance = x1,
    method = "interaction",
    options = list(n_bins = 2)
  ))
})

test_that("twinning warns about rows that repeat one another", {
  skip_if_not_installed("twinning")
  d <- sim_data()
  d2 <- rbind(d, d[1:20, ])
  set.seed(1)
  expect_warning(
    balanced_vfold_cv(d2, v = 5, balance = c(x1, x2), method = "twinning"),
    "40 rows have the same values",
    class = "balancedsample_repeated_rows"
  )
  # Other methods don't pair rows, and group keeps the copies together.
  set.seed(1)
  expect_no_warning(balanced_vfold_cv(d2, v = 5, balance = c(x1, x2)))
  set.seed(1)
  expect_no_warning(balanced_vfold_cv(
    d2,
    v = 5,
    balance = c(x1, x2),
    group = id,
    method = "twinning"
  ))
  # Ties on one column happen by chance and are not reported.
  set.seed(1)
  expect_no_warning(
    balanced_vfold_cv(mtcars, v = 2, balance = mpg, method = "twinning")
  )
})

test_that("the new warnings come once, even with repeats", {
  d <- sim_data()
  n_warn <- 0
  set.seed(1)
  withCallingHandlers(
    balanced_vfold_cv(
      d,
      v = 5,
      repeats = 3,
      balance = c(x1, x2, x3),
      method = "interaction"
    ),
    balancedsample_pooled_cells = function(w) {
      n_warn <<- n_warn + 1
      invokeRestart("muffleWarning")
    }
  )
  expect_equal(n_warn, 1)
})
