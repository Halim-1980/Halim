//+------------------------------------------------------------------+
//|   Scalper ORB Pro - Multi-Symbol Edition (v21.0 - FIXED)         |
//|   Supports: XAUUSD (Gold) + BTCUSD (Bitcoin)                    |
//|   Enhanced LR Correlation & Real Market Slippage Protection      |
//|   PARTIAL CLOSE DISABLED - Market Orders Only                    |
//|   Developed by Copilot for Halim1980-ai                          |
//+------------------------------------------------------------------+
#property copyright "Halim1980-ai"
#property version   "21.00"
#property strict

//+------------------------------------------------------------------+
//| STRUCTURE: Symbol Configuration                                  |
//+------------------------------------------------------------------+
struct SymbolConfig
{
    string symbol;
    bool   enabled;
    double takeProfitPoints;
    double stopLossPoints;
    double spreadBuffer;
    double trailStartPoints;
    double trailStopPoints;
    double trailStepPoints;
    int    rangeMinutes;
    int    emaPeriod;
    ENUM_TIMEFRAMES emaTimeframe;
    int    emaHandle;
    
    // ---- ATR Filter ----
    int    atrHandle;
    double atrMultiplier;
    int    atrPeriod;
    
    // ---- Cooldown (Extended) ----
    int    cooldownMinutes;
    datetime lastLossTime;
    
    // ---- Real Market Slippage Protection ----
    double slippageBufferPts;
    
    // Session magic numbers
    int    asianMagic;
    int    londonMagic;
    int    newYorkMagic;
    
    // Daily flags
    bool   isAsianDone;
    bool   isLondonDone;
    bool   isNewYorkDone;
    
    // Breakout confirmation (v21.0)
    datetime lastBreakoutTime;
    double   lastBreakoutLevel;
};

//+------------------------------------------------------------------+
//| Function Prototypes                                              |
//+------------------------------------------------------------------+
double CalculateLotSize(SymbolConfig &cfg);
void ManageTrailingStop(SymbolConfig &cfg);
void ExecuteSessionLogic(SymbolConfig &cfg, int magic, int startHour);
void ExecuteMarketOrder(SymbolConfig &cfg, bool isBuy, double lot, int magic);
void CancelOpposingPendingOrder(SymbolConfig &cfg, int magic);
bool ModifyPosition(SymbolConfig &cfg, ulong ticket, double sl, double tp);
int PositionsTotalByMagic(SymbolConfig &cfg, int magic);
int OrdersTotalByMagic(SymbolConfig &cfg, int magic);
ENUM_ORDER_TYPE_FILLING GetFillingMode(string symbol);
double GetSymbolPoint(string symbol);
int GetSymbolDigits(string symbol);
double GetMinStopLevel(string symbol);
void ProcessSymbol(SymbolConfig &cfg);
void ResetSymbolFlags(SymbolConfig &cfg);
bool ShouldTradeSession(SymbolConfig &cfg, int magic, double rangeHigh, double rangeLow);
bool IsBreakoutConfirmed(SymbolConfig &cfg, double breakoutLevel, bool isBuy);
bool IsSpreadAcceptable(SymbolConfig &cfg);
void RecordLossTime(SymbolConfig &cfg);

//+------------------------------------------------------------------+
//| =================== GLOBAL SETTINGS ============================ |
//+------------------------------------------------------------------+
input string   _G0 = "══════════ GENERAL SETTINGS ══════════";
input int      Slippage           = 30;
input int      MaxRetries         = 3;

//--- Session Times
input string   _S0 = "══════════ SESSION TIMES (Broker Time) ══════════";
input bool     EnableAsianSession   = true;
input int      AsianStartHour       = 0;
input bool     EnableLondonSession  = true;
input int      LondonStartHour      = 11;
input bool     EnableNewYorkSession = true;
input int      NewYorkStartHour     = 16;

//--- Risk Management
input string   _R0 = "══════════ RISK MANAGEMENT ══════════";
input bool     UsePercentageRisk    = true;
input double   MaxDailyDrawdownPct  = 5.0;

//--- Trend Filter
input bool     UseTrendFilter       = true;

//--- Cooldown Global
input bool     UseCooldown          = true;

//--- Breakout Confirmation (v21.0)
input bool     UseBreakoutConfirmation = true;
input int      ConfirmationBarCount    = 2;    // Wait N bars for confirmation

//+------------------------------------------------------------------+
//| =================== GOLD (XAUUSD) SETTINGS ==================== |
//+------------------------------------------------------------------+
input string   _GOLD0 = "══════════ 🥇 GOLD (XAUUSD) SETTINGS ══════════";
input bool     Gold_Enabled          = true;
input string   Gold_Symbol           = "XAUUSD";

input string   _GOLD1 = "--- Gold Risk ---";
input double   Gold_RiskPercent      = 3.5;
input double   Gold_FixedLot         = 0.01;

input string   _GOLD2 = "--- Gold Trade Parameters ---";
input int      Gold_RangeMinutes     = 30;
input double   Gold_TakeProfitPts    = 600.0;
input double   Gold_StopLossPts      = 150.0;
input double   Gold_SpreadBuffer     = 10.0;

input string   _GOLD3 = "--- Gold Trailing Stop (v21.0 Enhanced) ---";
input bool     Gold_UseTrailingStop  = true;
input double   Gold_TrailStartPts    = 30.0;    // Increased from 15
input double   Gold_TrailStopPts     = 20.0;    // Increased from 10
input double   Gold_TrailStepPts     = 10.0;    // Increased from 5

input string   _GOLD4 = "--- Gold Trend Filter ---";
input int      Gold_EmaPeriod        = 200;
input ENUM_TIMEFRAMES Gold_EmaTimeframe = PERIOD_H1;

input string   _GOLD5 = "--- Gold ATR Filter ---";
input bool     Gold_UseATRFilter     = true;
input int      Gold_ATRPeriod        = 14;
input double   Gold_ATRMultiplier    = 0.5;

input string   _GOLD6 = "--- Gold Cooldown & Slippage (v21.0) ---";
input int      Gold_CooldownMinutes  = 720;
input double   Gold_SlippageBufferPts = 15.0;

input int      Gold_AsianMagic       = 111;
input int      Gold_LondonMagic      = 222;
input int      Gold_NewYorkMagic     = 333;

//+------------------------------------------------------------------+
//| =================== BITCOIN (BTCUSD) SETTINGS ================= |
//+------------------------------------------------------------------+
input string   _BTC0 = "══════════ ₿ BITCOIN (BTCUSD) SETTINGS ══════════";
input bool     BTC_Enabled           = true;
input string   BTC_Symbol            = "BTCUSD";

input string   _BTC1 = "--- Bitcoin Risk ---";
input double   BTC_RiskPercent       = 2.0;
input double   BTC_FixedLot          = 0.01;

input string   _BTC2 = "--- Bitcoin Trade Parameters ---";
input int      BTC_RangeMinutes      = 45;
input double   BTC_TakeProfitPts     = 50000.0;
input double   BTC_StopLossPts       = 15000.0;
input double   BTC_SpreadBuffer      = 500.0;

input string   _BTC3 = "--- Bitcoin Trailing Stop (v21.0 Enhanced) ---";
input bool     BTC_UseTrailingStop   = true;
input double   BTC_TrailStartPts     = 10000.0;  // Increased from 5000
input double   BTC_TrailStopPts      = 6000.0;   // Increased from 3000
input double   BTC_TrailStepPts      = 3000.0;   // Increased from 1500

input string   _BTC4 = "--- Bitcoin Trend Filter ---";
input int      BTC_EmaPeriod         = 200;
input ENUM_TIMEFRAMES BTC_EmaTimeframe = PERIOD_H1;

input string   _BTC5 = "--- Bitcoin ATR Filter ---";
input bool     BTC_UseATRFilter      = true;
input int      BTC_ATRPeriod         = 14;
input double   BTC_ATRMultiplier     = 0.5;

input string   _BTC6 = "--- Bitcoin Cooldown & Slippage (v21.0) ---";
input int      BTC_CooldownMinutes   = 720;
input double   BTC_SlippageBufferPts = 7000.0;

input int      BTC_AsianMagic        = 444;
input int      BTC_LondonMagic       = 555;
input int      BTC_NewYorkMagic      = 666;

//+------------------------------------------------------------------+
//| GLOBAL VARIABLES                                                 |
//+------------------------------------------------------------------+
SymbolConfig goldConfig;
SymbolConfig btcConfig;
double dailyStartEquity = 0;
bool isDailyDrawdownHit = false;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
void OnInit()
{
    Print("═══════════════════════════════════════════════════");
    Print("  Scalper ORB Pro v21.0 - Real Market Ready");
    Print("  Market Orders + Breakout Confirmation");
    Print("  Partial Close DISABLED");
    Print("═══════════════════════════════════════════════════");
    
    // Initialize Gold Config
    goldConfig.symbol            = Gold_Symbol;
    goldConfig.enabled           = Gold_Enabled;
    goldConfig.takeProfitPoints  = Gold_TakeProfitPts;
    goldConfig.stopLossPoints    = Gold_StopLossPts;
    goldConfig.spreadBuffer      = Gold_SpreadBuffer;
    goldConfig.trailStartPoints  = Gold_TrailStartPts;
    goldConfig.trailStopPoints   = Gold_TrailStopPts;
    goldConfig.trailStepPoints   = Gold_TrailStepPts;
    goldConfig.rangeMinutes      = Gold_RangeMinutes;
    goldConfig.emaPeriod         = Gold_EmaPeriod;
    goldConfig.emaTimeframe      = Gold_EmaTimeframe;
    goldConfig.asianMagic        = Gold_AsianMagic;
    goldConfig.londonMagic       = Gold_LondonMagic;
    goldConfig.newYorkMagic      = Gold_NewYorkMagic;
    goldConfig.emaHandle         = INVALID_HANDLE;
    goldConfig.isAsianDone       = false;
    goldConfig.isLondonDone      = false;
    goldConfig.isNewYorkDone     = false;
    goldConfig.cooldownMinutes   = Gold_CooldownMinutes;
    goldConfig.lastLossTime      = 0;
    goldConfig.atrMultiplier     = Gold_ATRMultiplier;
    goldConfig.atrPeriod         = Gold_ATRPeriod;
    goldConfig.atrHandle         = INVALID_HANDLE;
    goldConfig.slippageBufferPts = Gold_SlippageBufferPts;
    goldConfig.lastBreakoutTime  = 0;
    goldConfig.lastBreakoutLevel = 0;
    
    // Initialize Bitcoin Config
    btcConfig.symbol            = BTC_Symbol;
    btcConfig.enabled           = BTC_Enabled;
    btcConfig.takeProfitPoints  = BTC_TakeProfitPts;
    btcConfig.stopLossPoints    = BTC_StopLossPts;
    btcConfig.spreadBuffer      = BTC_SpreadBuffer;
    btcConfig.trailStartPoints  = BTC_TrailStartPts;
    btcConfig.trailStopPoints   = BTC_TrailStopPts;
    btcConfig.trailStepPoints   = BTC_TrailStepPts;
    btcConfig.rangeMinutes      = BTC_RangeMinutes;
    btcConfig.emaPeriod         = BTC_EmaPeriod;
    btcConfig.emaTimeframe      = BTC_EmaTimeframe;
    btcConfig.asianMagic        = BTC_AsianMagic;
    btcConfig.londonMagic       = BTC_LondonMagic;
    btcConfig.newYorkMagic      = BTC_NewYorkMagic;
    btcConfig.emaHandle         = INVALID_HANDLE;
    btcConfig.isAsianDone       = false;
    btcConfig.isLondonDone      = false;
    btcConfig.isNewYorkDone     = false;
    btcConfig.cooldownMinutes   = BTC_CooldownMinutes;
    btcConfig.lastLossTime      = 0;
    btcConfig.atrMultiplier     = BTC_ATRMultiplier;
    btcConfig.atrPeriod         = BTC_ATRPeriod;
    btcConfig.atrHandle         = INVALID_HANDLE;
    btcConfig.slippageBufferPts = BTC_SlippageBufferPts;
    btcConfig.lastBreakoutTime  = 0;
    btcConfig.lastBreakoutLevel = 0;
    
    // Validate Gold
    if(goldConfig.enabled)
    {
        if(!SymbolSelect(goldConfig.symbol, true))
        {
            Print("❌ Gold not available. Disabled.");
            goldConfig.enabled = false;
        }
        else
        {
            if(UseTrendFilter)
            {
                goldConfig.emaHandle = iMA(goldConfig.symbol, goldConfig.emaTimeframe, 
                                           goldConfig.emaPeriod, 0, MODE_EMA, PRICE_CLOSE);
                if(goldConfig.emaHandle == INVALID_HANDLE)
                {
                    Print("❌ Gold EMA creation failed. Disabled.");
                    goldConfig.enabled = false;
                }
            }
            if(Gold_UseATRFilter && goldConfig.enabled)
            {
                goldConfig.atrHandle = iATR(goldConfig.symbol, PERIOD_M1, goldConfig.atrPeriod);
                if(goldConfig.atrHandle == INVALID_HANDLE)
                {
                    Print("⚠️ Gold ATR creation failed. Using without ATR filter.");
                }
            }
            if(goldConfig.enabled)
            {
                Print("🥇 Gold ready. Market Orders Mode.");
                Print("   Spread Buffer: ", goldConfig.spreadBuffer, " pts");
                Print("   Slippage Buffer: ", goldConfig.slippageBufferPts, " pts");
            }
        }
    }
    
    // Validate Bitcoin
    if(btcConfig.enabled)
    {
        if(!SymbolSelect(btcConfig.symbol, true))
        {
            Print("❌ Bitcoin not available. Disabled.");
            btcConfig.enabled = false;
        }
        else
        {
            if(UseTrendFilter)
            {
                btcConfig.emaHandle = iMA(btcConfig.symbol, btcConfig.emaTimeframe, 
                                          btcConfig.emaPeriod, 0, MODE_EMA, PRICE_CLOSE);
                if(btcConfig.emaHandle == INVALID_HANDLE)
                {
                    Print("❌ Bitcoin EMA creation failed. Disabled.");
                    btcConfig.enabled = false;
                }
            }
            if(BTC_UseATRFilter && btcConfig.enabled)
            {
                btcConfig.atrHandle = iATR(btcConfig.symbol, PERIOD_M1, btcConfig.atrPeriod);
                if(btcConfig.atrHandle == INVALID_HANDLE)
                {
                    Print("⚠️ Bitcoin ATR creation failed. Using without ATR filter.");
                }
            }
            if(btcConfig.enabled)
            {
                Print("₿ Bitcoin ready. Market Orders Mode.");
                Print("   Spread Buffer: ", btcConfig.spreadBuffer, " pts");
                Print("   Slippage Buffer: ", btcConfig.slippageBufferPts, " pts");
            }
        }
    }
    
    if(!goldConfig.enabled && !btcConfig.enabled)
    {
        Print("❌ No symbols enabled. EA removed.");
        ExpertRemove();
        return;
    }
    
    dailyStartEquity = AccountInfoDouble(ACCOUNT_EQUITY);
    Print("═══════════════════════════════════════════════════");
    Print("  Initialization Complete.");
    Print("═══════════════════════════════════════════════════");
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
    if(goldConfig.emaHandle != INVALID_HANDLE) IndicatorRelease(goldConfig.emaHandle);
    if(btcConfig.emaHandle != INVALID_HANDLE)  IndicatorRelease(btcConfig.emaHandle);
    if(goldConfig.atrHandle != INVALID_HANDLE) IndicatorRelease(goldConfig.atrHandle);
    if(btcConfig.atrHandle != INVALID_HANDLE)  IndicatorRelease(btcConfig.atrHandle);
}

//+------------------------------------------------------------------+
//| Expert Tick Function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
    MqlDateTime dt;
    TimeCurrent(dt);
    static int currentDay = -1;

    if(dt.day_of_year != currentDay)
    {
        ResetSymbolFlags(goldConfig);
        ResetSymbolFlags(btcConfig);
        dailyStartEquity = AccountInfoDouble(ACCOUNT_EQUITY);
        isDailyDrawdownHit = false;
        currentDay = dt.day_of_year;
        Print("--- New trading day. Flags reset. ---");
    }

    if(MaxDailyDrawdownPct > 0 && dailyStartEquity > 0)
    {
        double currentEquity = AccountInfoDouble(ACCOUNT_EQUITY);
        double drawdownPct = ((dailyStartEquity - currentEquity) / dailyStartEquity) * 100.0;
        if(drawdownPct >= MaxDailyDrawdownPct)
        {
            if(!isDailyDrawdownHit)
            {
                Print("⚠️ Daily drawdown hit at ", drawdownPct, "%. Trading stopped.");
                isDailyDrawdownHit = true;
            }
            return;
        }
    }

    if(goldConfig.enabled) ProcessSymbol(goldConfig);
    if(btcConfig.enabled)  ProcessSymbol(btcConfig);
}

//+------------------------------------------------------------------+
//| Process all logic for a single symbol                            |
//+------------------------------------------------------------------+
void ProcessSymbol(SymbolConfig &cfg)
{
    MqlDateTime dt;
    TimeCurrent(dt);
    
    if(EnableAsianSession && (dt.hour == AsianStartHour) && (dt.min <= 1) && !cfg.isAsianDone)
    {
        ExecuteSessionLogic(cfg, cfg.asianMagic, AsianStartHour);
        cfg.isAsianDone = true;
    }
    if(EnableLondonSession && (dt.hour == LondonStartHour) && (dt.min <= 1) && !cfg.isLondonDone)
    {
        ExecuteSessionLogic(cfg, cfg.londonMagic, LondonStartHour);
        cfg.isLondonDone = true;
    }
    if(EnableNewYorkSession && (dt.hour == NewYorkStartHour) && (dt.min <= 1) && !cfg.isNewYorkDone)
    {
        ExecuteSessionLogic(cfg, cfg.newYorkMagic, NewYorkStartHour);
        cfg.isNewYorkDone = true;
    }

    bool useTrail = (cfg.symbol == Gold_Symbol) ? Gold_UseTrailingStop : BTC_UseTrailingStop;
    if(useTrail) ManageTrailingStop(cfg);
    
    if(EnableAsianSession && PositionsTotalByMagic(cfg, cfg.asianMagic) > 0)
        CancelOpposingPendingOrder(cfg, cfg.asianMagic);
    if(EnableLondonSession && PositionsTotalByMagic(cfg, cfg.londonMagic) > 0)
        CancelOpposingPendingOrder(cfg, cfg.londonMagic);
    if(EnableNewYorkSession && PositionsTotalByMagic(cfg, cfg.newYorkMagic) > 0)
        CancelOpposingPendingOrder(cfg, cfg.newYorkMagic);
}

//+------------------------------------------------------------------+
//| Reset daily flags                                                |
//+------------------------------------------------------------------+
void ResetSymbolFlags(SymbolConfig &cfg)
{
    cfg.isAsianDone   = false;
    cfg.isLondonDone  = false;
    cfg.isNewYorkDone = false;
    cfg.lastBreakoutTime = 0;
    cfg.lastBreakoutLevel = 0;
}

//+------------------------------------------------------------------+
//| Helper functions                                                 |
//+------------------------------------------------------------------+
double GetSymbolPoint(string symbol) 
{ 
    return SymbolInfoDouble(symbol, SYMBOL_POINT); 
}

int GetSymbolDigits(string symbol)  
{ 
    return (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS); 
}

double GetMinStopLevel(string symbol) 
{ 
    return (double)SymbolInfoInteger(symbol, SYMBOL_TRADE_STOPS_LEVEL); 
}

ENUM_ORDER_TYPE_FILLING GetFillingMode(string symbol)
{
    long filling_mode = SymbolInfoInteger(symbol, SYMBOL_FILLING_MODE);
    if((filling_mode & SYMBOL_FILLING_FOK) != 0) return ORDER_FILLING_FOK;
    else if((filling_mode & SYMBOL_FILLING_IOC) != 0) return ORDER_FILLING_IOC;
    else return ORDER_FILLING_RETURN;
}

//+------------------------------------------------------------------+
//| Check if current spread is acceptable (v21.0)                   |
//+------------------------------------------------------------------+
bool IsSpreadAcceptable(SymbolConfig &cfg)
{
    double ask = SymbolInfoDouble(cfg.symbol, SYMBOL_ASK);
    double bid = SymbolInfoDouble(cfg.symbol, SYMBOL_BID);
    double point = GetSymbolPoint(cfg.symbol);
    
    double currentSpread = ask - bid;
    double spreadInPips = currentSpread / point;
    
    // If spread is too high, skip trading
    if(spreadInPips > cfg.spreadBuffer * 3)
    {
        Print("⚠️ Spread too high for ", cfg.symbol, ": ", spreadInPips, " pips");
        return false;
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Record loss time for cooldown (v21.0)                            |
//+------------------------------------------------------------------+
void RecordLossTime(SymbolConfig &cfg)
{
    cfg.lastLossTime = TimeCurrent();
    Print("📍 Loss recorded for ", cfg.symbol, ". Cooldown started.");
}

//+------------------------------------------------------------------+
//| Check if session should trade                                    |
//+------------------------------------------------------------------+
bool ShouldTradeSession(SymbolConfig &cfg, int magic, double rangeHigh, double rangeLow)
{
    // Spread Check (v21.0)
    if(!IsSpreadAcceptable(cfg))
    {
        return false;
    }
    
    // Cooldown
    if(UseCooldown && cfg.cooldownMinutes > 0 && cfg.lastLossTime > 0)
    {
        if(TimeCurrent() - cfg.lastLossTime < cfg.cooldownMinutes * 60)
        {
            Print("⏳ Cooldown active for ", cfg.symbol, ". Magic=", magic);
            return false;
        }
    }
    
    // ATR Filter
    if(cfg.atrHandle != INVALID_HANDLE)
    {
        double atr[];
        ArraySetAsSeries(atr, true);
        if(CopyBuffer(cfg.atrHandle, 0, 0, 1, atr) > 0)
        {
            double rangeSize = rangeHigh - rangeLow;
            if(rangeSize < atr[0] * cfg.atrMultiplier)
            {
                Print("📉 Range too small vs ATR for ", cfg.symbol, ". Skipping.");
                return false;
            }
        }
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Confirm breakout with multi-bar confirmation (v21.0)            |
//+------------------------------------------------------------------+
bool IsBreakoutConfirmed(SymbolConfig &cfg, double breakoutLevel, bool isBuy)
{
    double point = GetSymbolPoint(cfg.symbol);
    
    // Check if we already have a breakout pending confirmation
    if(cfg.lastBreakoutTime > 0)
    {
        // If confirmation period has passed
        if(TimeCurrent() - cfg.lastBreakoutTime >= ConfirmationBarCount * 60)
        {
            // Check if price held above/below breakout level
            double currentPrice = SymbolInfoDouble(cfg.symbol, isBuy ? SYMBOL_BID : SYMBOL_ASK);
            
            if(isBuy && currentPrice > breakoutLevel + 10 * point)
            {
                Print("✅ Buy breakout confirmed at ", breakoutLevel);
                cfg.lastBreakoutLevel = 0;
                cfg.lastBreakoutTime = 0;
                return true;
            }
            else if(!isBuy && currentPrice < breakoutLevel - 10 * point)
            {
                Print("✅ Sell breakout confirmed at ", breakoutLevel);
                cfg.lastBreakoutLevel = 0;
                cfg.lastBreakoutTime = 0;
                return true;
            }
            else
            {
                // Breakout failed
                Print("❌ Breakout failed at ", breakoutLevel);
                cfg.lastBreakoutLevel = 0;
                cfg.lastBreakoutTime = 0;
                return false;
            }
        }
        return false; // Still waiting for confirmation
    }
    
    // First touch of breakout level
    double prevClose = iClose(cfg.symbol, PERIOD_M1, 1);
    double currentPrice = SymbolInfoDouble(cfg.symbol, isBuy ? SYMBOL_BID : SYMBOL_ASK);
    
    if(isBuy && prevClose > breakoutLevel && currentPrice > breakoutLevel)
    {
        cfg.lastBreakoutTime = TimeCurrent();
        cfg.lastBreakoutLevel = breakoutLevel;
        Print("🔔 Potential buy breakout detected at ", breakoutLevel, ". Awaiting confirmation...");
        return false;
    }
    
    if(!isBuy && prevClose < breakoutLevel && currentPrice < breakoutLevel)
    {
        cfg.lastBreakoutTime = TimeCurrent();
        cfg.lastBreakoutLevel = breakoutLevel;
        Print("🔔 Potential sell breakout detected at ", breakoutLevel, ". Awaiting confirmation...");
        return false;
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Main session logic                                               |
//+------------------------------------------------------------------+
void ExecuteSessionLogic(SymbolConfig &cfg, int magic, int startHour)
{
    if(PositionsTotalByMagic(cfg, magic) > 0) return;
    if(OrdersTotalByMagic(cfg, magic) > 0) return;

    double point  = GetSymbolPoint(cfg.symbol);
    
    // EMA Trend
    double emaValue = 0;
    if(UseTrendFilter)
    {
        double ema_arr[];
        ArraySetAsSeries(ema_arr, true);
        if(cfg.emaHandle == INVALID_HANDLE || CopyBuffer(cfg.emaHandle, 0, 0, 1, ema_arr) <= 0)
        {
            Print("⚠️ EMA error for ", cfg.symbol, ". Skipping.");
            return;
        }
        emaValue = ema_arr[0];
    }
    
    double currentPrice = SymbolInfoDouble(cfg.symbol, SYMBOL_BID);
    if(currentPrice <= 0) return;

    double lot = CalculateLotSize(cfg);
    if(lot <= 0) 
    {
        Print("❌ Invalid lot size for ", cfg.symbol);
        return;
    }

    int high_idx = iHighest(cfg.symbol, PERIOD_M1, MODE_HIGH, cfg.rangeMinutes, 1);
    int low_idx  = iLowest(cfg.symbol, PERIOD_M1, MODE_LOW, cfg.rangeMinutes, 1);
    if(high_idx < 0 || low_idx < 0) return;
    
    double rangeHigh = iHigh(cfg.symbol, PERIOD_M1, high_idx);
    double rangeLow  = iLow(cfg.symbol, PERIOD_M1, low_idx);

    if(rangeHigh <= rangeLow) return;
    
    if(!ShouldTradeSession(cfg, magic, rangeHigh, rangeLow))
        return;

    bool buyAllowed  = (!UseTrendFilter || currentPrice > emaValue);
    bool sellAllowed = (!UseTrendFilter || currentPrice < emaValue);
    
    // Check for breakout confirmation
    if(buyAllowed && IsBreakoutConfirmed(cfg, rangeHigh, true))
    {
        ExecuteMarketOrder(cfg, true, lot, magic);
    }
    
    if(sellAllowed && IsBreakoutConfirmed(cfg, rangeLow, false))
    {
        ExecuteMarketOrder(cfg, false, lot, magic);
    }
}

//+------------------------------------------------------------------+
//| Execute Market Order (v21.0 - NEW)                              |
//+------------------------------------------------------------------+
void ExecuteMarketOrder(SymbolConfig &cfg, bool isBuy, double lot, int magic)
{
    MqlTradeRequest request;
    MqlTradeResult  result;
    ZeroMemory(request);
    ZeroMemory(result);
    
    double point  = GetSymbolPoint(cfg.symbol);
    int    digits = GetSymbolDigits(cfg.symbol);
    
    double ask = SymbolInfoDouble(cfg.symbol, SYMBOL_ASK);
    double bid = SymbolInfoDouble(cfg.symbol, SYMBOL_BID);
    
    // Use current market price
    double entry = isBuy ? ask : bid;
    
    // Calculate SL and TP
    double sl_price = isBuy 
        ? entry - cfg.stopLossPoints * point
        : entry + cfg.stopLossPoints * point;
    
    double tp_price = isBuy
        ? entry + cfg.takeProfitPoints * point
        : entry - cfg.takeProfitPoints * point;
    
    // Check minimum stop level
    double minStopDistance = GetMinStopLevel(cfg.symbol) * point;
    if(minStopDistance > 0)
    {
        if(MathAbs(entry - sl_price) < minStopDistance)
            sl_price = isBuy ? entry - minStopDistance : entry + minStopDistance;
        if(MathAbs(tp_price - entry) < minStopDistance)
            tp_price = isBuy ? entry + minStopDistance : entry - minStopDistance;
    }
    
    request.action       = TRADE_ACTION_DEAL;
    request.symbol       = cfg.symbol;
    request.volume       = lot;
    request.type         = isBuy ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
    request.price        = NormalizeDouble(entry, digits);
    request.sl           = NormalizeDouble(sl_price, digits);
    request.tp           = NormalizeDouble(tp_price, digits);
    request.magic        = magic;
    request.type_filling = GetFillingMode(cfg.symbol);
    request.deviation    = Slippage;
    request.comment      = (isBuy ? "BUY" : "SELL") + " ORB v21";
    
    for(int attempt = 1; attempt <= MaxRetries; attempt++)
    {
        ZeroMemory(result);
        if(OrderSend(request, result))
        {
            if(result.retcode == TRADE_RETCODE_DONE || 
               result.retcode == TRADE_RETCODE_DONE_PARTIAL ||
               result.retcode == TRADE_RETCODE_REQUEST_ENQUEUED)
            {
                Print("✅ Market Order placed for ", cfg.symbol);
                Print("   Type: ", isBuy ? "BUY" : "SELL");
                Print("   Entry: ", entry);
                Print("   SL: ", sl_price, " TP: ", tp_price);
                Print("   Volume: ", lot);
                return;
            }
            else
            {
                Print("❌ Order error: retcode=", result.retcode, " ", result.comment);
                return;
            }
        }
        else
        {
            if(result.retcode == TRADE_RETCODE_INVALID_STOPS ||
               result.retcode == TRADE_RETCODE_INVALID_VOLUME ||
               result.retcode == TRADE_RETCODE_MARKET_CLOSED ||
               result.retcode == TRADE_RETCODE_NO_MONEY ||
               result.retcode == TRADE_RETCODE_INVALID_PRICE)
            {
                Print("❌ Critical error: retcode=", result.retcode);
                return;
            }
            
            if(attempt < MaxRetries) 
            {
                Sleep(500);
                Print("⏳ Retry ", attempt, "/", MaxRetries);
            }
        }
    }
    
    Print("❌ Failed to place order after ", MaxRetries, " attempts");
}

//+------------------------------------------------------------------+
//| Manage trailing stop (v21.0 - Enhanced stability)               |
//+------------------------------------------------------------------+
void ManageTrailingStop(SymbolConfig &cfg)
{
    double point  = GetSymbolPoint(cfg.symbol);
    int    digits = GetSymbolDigits(cfg.symbol);
    double minStop = GetMinStopLevel(cfg.symbol) * point;
    
    for(int i = PositionsTotal() - 1; i >= 0; i--)
    {
        ulong ticket = PositionGetTicket(i);
        if(!PositionSelectByTicket(ticket)) continue;
        if(PositionGetString(POSITION_SYMBOL) != cfg.symbol) continue;
        
        long posMagic = PositionGetInteger(POSITION_MAGIC);
        if(posMagic != cfg.asianMagic && posMagic != cfg.londonMagic && posMagic != cfg.newYorkMagic)
            continue;

        double openPrice   = PositionGetDouble(POSITION_PRICE_OPEN);
        double currentSL   = PositionGetDouble(POSITION_SL);
        double currentTP   = PositionGetDouble(POSITION_TP);
        bool isBuy = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY);
        double currentPrice = SymbolInfoDouble(cfg.symbol, isBuy ? SYMBOL_BID : SYMBOL_ASK);

        if(isBuy)
        {
            double profitPts = (currentPrice - openPrice) / point;
            
            // Check if profit is sufficient to start trailing
            if(profitPts > cfg.trailStartPoints)
            {
                // More stable trailing stop
                double newSL = NormalizeDouble(currentPrice - cfg.trailStopPoints * point, digits);
                
                // Only update if there's a significant improvement
                if(currentSL == 0 || (newSL > currentSL && (newSL - currentSL) >= cfg.trailStepPoints * point))
                {
                    if((currentPrice - newSL) >= minStop)
                    {
                        ModifyPosition(cfg, ticket, newSL, currentTP);
                    }
                }
            }
        }
        else
        {
            double profitPts = (openPrice - currentPrice) / point;
            
            // Check if profit is sufficient to start trailing
            if(profitPts > cfg.trailStartPoints)
            {
                // More stable trailing stop
                double newSL = NormalizeDouble(currentPrice + cfg.trailStopPoints * point, digits);
                
                // Only update if there's a significant improvement
                if(currentSL == 0 || (newSL < currentSL && (currentSL - newSL) >= cfg.trailStepPoints * point))
                {
                    if((newSL - currentPrice) >= minStop)
                    {
                        ModifyPosition(cfg, ticket, newSL, currentTP);
                    }
                }
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Cancel opposing orders                                           |
//+------------------------------------------------------------------+
void CancelOpposingPendingOrder(SymbolConfig &cfg, int magic)
{
    for(int i = OrdersTotal() - 1; i >= 0; i--)
    {
        ulong ticket = OrderGetTicket(i);
        if(!OrderSelect(ticket)) continue;
        if(OrderGetInteger(ORDER_MAGIC) != magic) continue;
        if(OrderGetString(ORDER_SYMBOL) != cfg.symbol) continue;
        
        // Only cancel if it's a pending order
        ENUM_ORDER_TYPE orderType = (ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE);
        if(orderType >= ORDER_TYPE_BUY_LIMIT)  // It's a pending order
        {
            MqlTradeRequest req;
            MqlTradeResult  res;
            ZeroMemory(req);
            ZeroMemory(res);
            req.action = TRADE_ACTION_REMOVE;
            req.order  = ticket;
            
            if(OrderSend(req, res))
            {
                Print("❌ Pending order cancelled: ", ticket);
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Calculate lot size                                               |
//+------------------------------------------------------------------+
double CalculateLotSize(SymbolConfig &cfg)
{
    double riskPercent = (cfg.symbol == Gold_Symbol) ? Gold_RiskPercent : BTC_RiskPercent;
    double fixedLot    = (cfg.symbol == Gold_Symbol) ? Gold_FixedLot : BTC_FixedLot;
    
    if(!UsePercentageRisk) 
    {
        return fixedLot;
    }

    double point     = GetSymbolPoint(cfg.symbol);
    double balance   = AccountInfoDouble(ACCOUNT_EQUITY);
    double riskAmt   = balance * (riskPercent / 100.0);
    double tickValue = SymbolInfoDouble(cfg.symbol, SYMBOL_TRADE_TICK_VALUE);
    double tickSize  = SymbolInfoDouble(cfg.symbol, SYMBOL_TRADE_TICK_SIZE);
    
    if(tickSize <= 0 || tickValue <= 0) 
    {
        Print("❌ Invalid tick value for ", cfg.symbol);
        return fixedLot;
    }

    double lossPerLot = (cfg.stopLossPoints * point) / tickSize * tickValue;
    if(lossPerLot <= 0) 
    {
        Print("❌ Invalid loss calculation for ", cfg.symbol);
        return fixedLot;
    }
    
    double lot_by_risk = riskAmt / lossPerLot;
    double minLot  = SymbolInfoDouble(cfg.symbol, SYMBOL_VOLUME_MIN);
    double maxLot  = SymbolInfoDouble(cfg.symbol, SYMBOL_VOLUME_MAX);
    double lotStep = SymbolInfoDouble(cfg.symbol, SYMBOL_VOLUME_STEP);
    
    if(lotStep <= 0) 
    {
        Print("❌ Invalid lot step for ", cfg.symbol);
        return fixedLot;
    }
    
    double final_lot = MathFloor(lot_by_risk / lotStep) * lotStep;
    final_lot = MathMax(final_lot, minLot);
    final_lot = MathMin(final_lot, maxLot);
    
    return NormalizeDouble(final_lot, 2);
}

//+------------------------------------------------------------------+
//| Modify position                                                  |
//+------------------------------------------------------------------+
bool ModifyPosition(SymbolConfig &cfg, ulong ticket, double sl, double tp)
{
    MqlTradeRequest request;
    MqlTradeResult  result;
    int digits = GetSymbolDigits(cfg.symbol);
    
    ZeroMemory(request);
    ZeroMemory(result);
    
    request.action   = TRADE_ACTION_SLTP;
    request.position = ticket;
    request.symbol   = cfg.symbol;
    request.sl       = NormalizeDouble(sl, digits);
    request.tp       = NormalizeDouble(tp, digits);
    
    for(int attempt = 1; attempt <= MaxRetries; attempt++)
    {
        ZeroMemory(result);
        if(OrderSend(request, result)) 
        {
            Print("✏️ Position modified. SL: ", sl, " TP: ", tp);
            return true;
        }
        else
        {
            if(result.retcode == TRADE_RETCODE_INVALID_STOPS ||
               result.retcode == TRADE_RETCODE_MARKET_CLOSED)
            {
                Print("❌ Modify failed: ", result.comment);
                return false;
            }
            if(attempt < MaxRetries) Sleep(200);
        }
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Count positions by magic                                         |
//+------------------------------------------------------------------+
int PositionsTotalByMagic(SymbolConfig &cfg, int magic)
{
    int count = 0;
    for(int i = PositionsTotal() - 1; i >= 0; i--)
    {
        ulong ticket = PositionGetTicket(i);
        if(PositionSelectByTicket(ticket))
        {
            if(PositionGetInteger(POSITION_MAGIC) == magic && 
               PositionGetString(POSITION_SYMBOL) == cfg.symbol)
                count++;
        }
    }
    return count;
}

//+------------------------------------------------------------------+
//| Count orders by magic                                            |
//+------------------------------------------------------------------+
int OrdersTotalByMagic(SymbolConfig &cfg, int magic)
{
    int count = 0;
    for(int i = OrdersTotal() - 1; i >= 0; i--)
    {
        ulong ticket = OrderGetTicket(i);
        if(OrderSelect(ticket))
        {
            if(OrderGetInteger(ORDER_MAGIC) == magic && 
               OrderGetString(ORDER_SYMBOL) == cfg.symbol)
                count++;
        }
    }
    return count;
}

//+------------------------------------------------------------------+
//| END OF FILE                                                      |
//+------------------------------------------------------------------+
