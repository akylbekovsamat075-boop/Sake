//+------------------------------------------------------------------+
//|                                         XM_Gold_Signal_Pro.mq5   |
//|                                  Copyright 2024, Trading Expert  |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, Trading Expert"
#property link      "https://www.mql5.com"
#property version   "1.00"
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

//--- input parameters
input int      InpEMA_Fast = 50;          // Fast EMA Period
input int      InpEMA_Slow = 200;         // Slow EMA Period
input int      InpRSI_Period = 14;        // RSI Period
input int      InpATR_Period = 14;        // ATR Period
input double   InpRiskReward1 = 1.5;      // Risk:Reward TP1
input double   InpRiskReward2 = 3.0;      // Risk:Reward TP2

//--- indicator handles
int handleEMA_Fast;
int handleEMA_Slow;
int handleRSI;
int handleATR;

//+------------------------------------------------------------------+
//| Custom indicator initialization function                         |
//+------------------------------------------------------------------+
int OnInit()
{
   handleEMA_Fast = iMA(_Symbol, _Period, InpEMA_Fast, 0, MODE_EMA, PRICE_CLOSE);
   handleEMA_Slow = iMA(_Symbol, _Period, InpEMA_Slow, 0, MODE_EMA, PRICE_CLOSE);
   handleRSI = iRSI(_Symbol, _Period, InpRSI_Period, PRICE_CLOSE);
   handleATR = iATR(_Symbol, _Period, InpATR_Period);

   if(handleEMA_Fast == INVALID_HANDLE || handleEMA_Slow == INVALID_HANDLE ||
      handleRSI == INVALID_HANDLE || handleATR == INVALID_HANDLE)
   {
      Print("Error creating handles");
      return(INIT_FAILED);
   }

   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Custom indicator iteration function                              |
//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
{
   if(rates_total < InpEMA_Slow + 1) return(0);

   static datetime lastSignalTime = 0;

   // We only analyze completed bars
   if(time[rates_total-1] == lastSignalTime) return(rates_total);

   double emaFast[], emaSlow[], rsi[], atr[];
   ArraySetAsSeries(emaFast, true);
   ArraySetAsSeries(emaSlow, true);
   ArraySetAsSeries(rsi, true);
   ArraySetAsSeries(atr, true);

   if(CopyBuffer(handleEMA_Fast, 0, 0, 2, emaFast) < 2) return(0);
   if(CopyBuffer(handleEMA_Slow, 0, 0, 2, emaSlow) < 2) return(0);
   if(CopyBuffer(handleRSI, 0, 0, 2, rsi) < 2) return(0);
   if(CopyBuffer(handleATR, 0, 0, 2, atr) < 2) return(0);

   double currentPrice = close[rates_total-1];
   bool buySignal = (emaFast[0] > emaSlow[0]) && (rsi[0] < 45) && (rsi[1] < rsi[0]);
   bool sellSignal = (emaFast[0] < emaSlow[0]) && (rsi[0] > 55) && (rsi[1] > rsi[0]);

   if(buySignal || sellSignal)
   {
      string type = buySignal ? "ПОКУПКА" : "ПРОДАЖА";
      string emoji = buySignal ? "📈" : "📉";

      double sl, tp1, tp2;
      double risk = 2.0 * atr[0];

      if(buySignal)
      {
         sl = currentPrice - risk;
         tp1 = currentPrice + risk * InpRiskReward1;
         tp2 = currentPrice + risk * InpRiskReward2;
      }
      else
      {
         sl = currentPrice + risk;
         tp1 = currentPrice - risk * InpRiskReward1;
         tp2 = currentPrice - risk * InpRiskReward2;
      }

      string message = StringFormat("%s Торговый план (%s) Золото\n" +
                                   "🔹 Зона входа: %.2f - %.2f\n" +
                                   "🔻 Стоп-лосс: %.2f\n" +
                                   "🎯 Тейк-профит:\n" +
                                   "• TP1: %.2f\n" +
                                   "• TP2: %.2f",
                                   emoji, type,
                                   buySignal ? currentPrice - (atr[0]*0.2) : currentPrice + (atr[0]*0.2),
                                   buySignal ? currentPrice + (atr[0]*0.2) : currentPrice - (atr[0]*0.2),
                                   sl, tp1, tp2);

      Alert(message);
      lastSignalTime = time[rates_total-1];
   }

   return(rates_total);
}
