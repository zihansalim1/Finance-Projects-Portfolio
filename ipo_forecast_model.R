# Forecasting IPO Intent Listings with Systematic Factors
# MFIN 8852.01 Financial Econometrics, Boston College (December 2025)
# Authors: Patrick McManus, Zihan Salim, Colin Peattie
#
# Source: code appendix of the final paper (IPO_Forecasting_Paper.pdf).
# Data: monthly Bloomberg series, Jan 1990 - Sep 2025 (not included; Bloomberg license).
# Expected input: "R Data XLSX.xlsx" with columns Date, Count_of_IPO_Intent_Announcements,
#   SPX_Log_1Y_Return, SPX_Log_Cumulative_Return, Consensus_Estimated_1Y_EPS_Rolling_1Y_Average,
#   US10YR_6M_Change, VIX_1YR_Change

library(dplyr)
library(lubridate)
library(readxl)
library(performance)
library(sandwich)
library(mosaic)
library(tseries)
library(car)
library(MASS)
library(lmtest)
# ===== prep =====
options(scipen=99)
file_path <- "R Data XLSX.xlsx"
# XLSX import
df <- read_excel(file_path, sheet=1)
# "lead" variable - how much to lead the IPO count by, relative to the coefficients.
# This is so we can predict IPO intent listings
h <- 1
# ===== model: EPS and SPX cumulative return are multicollinear =====
ipo_intent_model <- df %>% # create new df to use for the MLR
mutate(
  ipo_intent_lead = dplyr::lead(Count_of_IPO_Intent_Announcements, h) # create new column of y with a lead
) %>%
tidyr::drop_na(ipo_intent_lead) # destroys any y rows with NA (no errors)
fit <- lm(
  ipo_intent_lead ~
  SPX_Log_1Y_Return +
  SPX_Log_Cumulative_Return +
  Consensus_Estimated_1Y_EPS_Rolling_1Y_Average +
  US10YR_6M_Change +
  VIX_1YR_Change,
  data = ipo_intent_model
)

# ===== model 2 - residualization to remove multicollinearity =====
# EPS is collinear with SPX_Log_Cumulative_Return, so we residualize EPS against SPX
eps_model <- lm(
  Consensus_Estimated_1Y_EPS_Rolling_1Y_Average ~ SPX_Log_Cumulative_Return,
  data = ipo_intent_model
)
ipo_intent_model <- ipo_intent_model %>%
mutate(EPS_unique = residuals(eps_model))
fit2 <- lm(
  ipo_intent_lead ~
  SPX_Log_1Y_Return +
  SPX_Log_Cumulative_Return +
  EPS_unique +
  US10YR_6M_Change +
  VIX_1YR_Change,
  data = ipo_intent_model
)
# ===== model 3 - outliers removed to observe change =====
file_path_o <- "R Data XLSX - Outliers Removed.xlsx"
# XLSX import
df_o <- read_excel(file_path_o, sheet=1)
ipo_intent_model_o <- df_o %>%
mutate(
  ipo_intent_lead_o = dplyr::lead(Count_of_IPO_Intent_Announcements, h) # create new column of y with a lead
) %>%
tidyr::drop_na(ipo_intent_lead_o) # destroys any y rows with NA (no errors)
eps_model_o <- lm(
  Consensus_Estimated_1Y_EPS_Rolling_1Y_Average ~ SPX_Log_Cumulative_Return,
  data = ipo_intent_model_o
)
ipo_intent_model_o <- ipo_intent_model_o %>%
mutate(EPS_unique = residuals(eps_model_o))

fit3 <- lm(
  ipo_intent_lead_o ~
  SPX_Log_1Y_Return +
  EPS_unique +
  SPX_Log_Cumulative_Return +
  US10YR_6M_Change +
  VIX_1YR_Change,
  data = ipo_intent_model_o
)
# ===== output and assumption tests =====
summary(fit)
summary(fit2)
summary(fit3)
par(mfrow = c(2, 2))
plot(fit)
plot(fit2)
plot(fit3)
par(mfrow = c(1, 1))
# FIT2
# autocorrelation / multicollinearity
cor(dplyr::select(ipo_intent_model,
    SPX_Log_1Y_Return,
    Consensus_Estimated_1Y_EPS_Rolling_1Y_Average,
    SPX_Log_Cumulative_Return,
    US10YR_6M_Change,
    VIX_1YR_Change),
  use = "complete") %>% round(digits = 4)
cor(dplyr::select(ipo_intent_model,
    SPX_Log_1Y_Return,
    EPS_unique,
    SPX_Log_Cumulative_Return,
    US10YR_6M_Change,
    VIX_1YR_Change),
  use = "complete") %>% round(digits = 4)
vif(fit2)
# Goldfeld-Quandt test (heteroskedasticity) - F distribution
gqtest(fit2, order.by = ~ fitted(fit2))

# Durbin-Watson test (autocorrelation of errors)
dwtest(fit2, alternative=c("two.sided"))
# Bera-Jarque test (normality)
jarque.bera.test(residuals(fit2))
# Newey-West robust SEs -> provides robust SEs for autocorrelation and heteroskedasticity
coeftest(fit2, vcov = NeweyWest(fit2, lag = 6, prewhite = FALSE))
# ===== OOS data test =====
# model formula to avoid repeating
model_formula <- ipo_intent_lead ~
SPX_Log_1Y_Return +
SPX_Log_Cumulative_Return +
EPS_unique +
US10YR_6M_Change +
VIX_1YR_Change
run_oos_expanding <- function(data, oos_start_idx) {
  n <- nrow(data)
  # Indices of OOS observations
  oos_indices <- oos_start_idx:n
  n_oos <- length(oos_indices)
  preds <- numeric(n_oos)
  actual <- data$ipo_intent_lead[oos_indices]
  # Expanding-window loop
  for (k in seq_along(oos_indices)) {
    i <- oos_indices[k]
    train_data <- data[1:(i - 1), ] # all data up to t-1
    model_i <- lm(model_formula, data = train_data)
    preds[k] <- predict(model_i, newdata = data[i, , drop = FALSE])
  }

  results <- data.frame(
    actual = actual,
    predicted = preds,
    error = preds - actual
  )
  # Error metrics
  MAE <- mean(abs(results$error))
  RMSE <- sqrt(mean(results$error^2))
  MAPE <- mean(abs(results$error / results$actual)) * 100
  # Benchmark: mean of training sample up to first OOS
  train_mean <- mean(data$ipo_intent_lead[1:(oos_start_idx - 1)])
  oos_r2 <- 1 - sum(results$error^2) /
  sum((results$actual - train_mean)^2)
  # Mean Directional Accuracy (MDA)
  dy_actual <- diff(results$actual)
  dy_pred <- diff(results$predicted)
  nonzero_idx <- dy_actual != 0
  MDA <- mean(
    sign(dy_actual[nonzero_idx]) == sign(dy_pred[nonzero_idx])
  )
  list(
    results = results,
    MAE = MAE,
    RMSE = RMSE,
    MAPE = MAPE,
    OOS_R2 = oos_r2,
    MDA = MDA,
    oos_start_idx = oos_start_idx
  )
}
df_oos <- ipo_intent_model
n <- nrow(df_oos)
window_size <- 12 # minimum training length
# 1) Start near the beginning
start1 <- window_size + 1

# 2) Start OOS at ~1/3 of the dataset (but not before minimum training size)
start2 <- max(window_size + 1, floor(n / 3))
# 3) Start OOS at ~2/3 of the dataset
start3 <- max(window_size + 1, floor(2 * n / 3))
oos_1 <- run_oos_expanding(df_oos, start1)
oos_2 <- run_oos_expanding(df_oos, start2)
oos_3 <- run_oos_expanding(df_oos, start3)
# Inspect metrics
oos_1$MAE; oos_1$OOS_R2; oos_1$MDA
oos_2$MAE; oos_2$OOS_R2; oos_2$MDA
oos_3$MAE; oos_3$OOS_R2; oos_3$MDA
res1 <- oos_1$results
plot(
  res1$actual, type = "l", col = "black", lwd = 2,
  ylab = "IPO Intent Listings", xlab = "OOS Time Index",
  main = "OOS 1: 12M After Start of Data"
)
lines(res1$predicted, col = "red", lwd = 2)
legend("topleft", legend = c("Actual", "Predicted"),
  col = c("black", "red"), lwd = 2)
res2 <- oos_2$results
plot(
  res2$actual, type = "l", col = "black", lwd = 2,
  ylab = "IPO Intent Listings", xlab = "OOS Time Index",
  main = "OOS 2: 12M After 1/3 Through Data"
)
lines(res2$predicted, col = "red", lwd = 2)
legend("topleft", legend = c("Actual", "Predicted"),
  col = c("black", "red"), lwd = 2)
res3 <- oos_3$results
plot(
  res3$actual, type = "l", col = "black", lwd = 2,
  ylab = "IPO Intent Listings", xlab = "OOS Time Index",
  main = "OOS 3: 12M After 2/3 Through Data"
)

lines(res3$predicted, col = "red", lwd = 2)
legend("topleft", legend = c("Actual", "Predicted"),
  col = c("black", "red"), lwd = 2)
# ===== model charts =====
# LINE comparing actual and fitted
ipo_intent_model$predicted_in_sample <- fitted(fit2)
plot(
  ipo_intent_model$Date, ipo_intent_model$ipo_intent_lead,
  type = "l", col = "black", lwd = 2,
  xlab = "Time", ylab = "IPO Intent Listings",
  main = "Actual vs Fitted IPO Intent Listings"
)
lines(
  ipo_intent_model$Date, ipo_intent_model$predicted_in_sample,
  col = "red", lwd = 2
)
legend(
  "topleft",
  legend = c("Actual", "Fitted"),
  col = c("black", "red"),
  lwd = 2
)
