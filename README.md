# A Replication of the Bet Against Beta Model: A Simplified Application Using the S&P 500

**Course:** MFIN 8803.02, Quantitative Portfolio Management, Boston College (May 2026)
**Authors:** Patrick McManus, Zihan Salim, Murphy Smith
**Paper:** [Betting_Against_Beta_Paper.pdf](Betting_Against_Beta_Paper.pdf)

## Question
Does a smaller, retail-scale version of Frazzini and Pedersen's (2014) *Betting Against Beta* (BAB) strategy still work? Our version uses only S&P 500 constituents and rebalances monthly.

## Data
- **Universe:** month-end S&P 500 constituents (Bloomberg MEMB), mapped to CUSIPs. 18 stocks (1.43%) could not be matched and were excluded.
- **Returns:** total monthly stock returns from CRSP/Compustat via WRDS; S&P 500 Total Return Index from Refinitiv.
- **Risk-free rate and regimes:** 1-month T-bill and effective Fed Funds rate from FRED.
- **Sample:** July 2006 to March 2026, split into five Fed Funds rate regimes.

## Method
1. **Beta estimation.** Each stock's beta is the rolling 1-year volatility ratio to the market, times a rolling 5-year correlation, following Frazzini and Pedersen.
2. **Portfolios.** Each month, stocks are split at the median beta into high-beta and low-beta portfolios. Within each, weights scale with each stock's distance from the average beta.
3. **BAB factor.** The strategy goes long the low-beta portfolio levered to a beta of 1 and short the high-beta portfolio de-levered to a beta of 1. This makes it beta-neutral ex ante.
4. **Evaluation.** Each regime is scored on cumulative and annualized returns, Sharpe ratio, maximum drawdown, alpha regressions against the market, and turnover cost scenarios at 5, 15 and 25 bps.

## Key findings
- BAB **outperformed during disruptions to risk-seeking**, such as the exit from zero rates in 2015 and the onset of the pandemic. It **underperformed during high-beta, AI/tech-led rallies** after 2022.
- The average ex-ante beta was about 0, so the portfolio was beta-neutral as intended. The realized beta was 0.59, which reflects the narrow range of betas among large caps.
- Alphas were mostly not statistically significant. The smaller universe reproduces the original paper's **thesis** but not its **statistical significance**.
- Average monthly turnover was 22.8%. At a 5 bps bid-ask cost, trading costs were not materially detrimental to BAB's relative performance in any regime. Shorting costs were not modeled.

![BAB vs. market and Fed Funds rate](figures/bab_vs_market_fed_funds.png)
![Low-, high-, and BAB portfolio performance](figures/low_high_bab_performance.png)

*Data and spreadsheets are not included because of Bloomberg, WRDS, and Refinitiv licensing.*
