USE US_Housing_DW;
GO
CREATE VIEW dbo.Rates_Quarterly AS
SELECT q.PERIOD,q.[YEAR],q.[QUARTER],
       COUNT(w.observation_date) AS N_Weekly_Observations
FROM dbo.DimQuarter q
LEFT JOIN dbo.Rates_Weekly w ON w.PERIOD=q.PERIOD
GROUP BY q.PERIOD,q.[YEAR],q.[QUARTER];
GO
CREATE VIEW dbo.ML_State_Quarter AS
SELECT h.state AS State,h.yr AS [YEAR],h.qtr AS [QUARTER],h.PERIOD,
       h.index_sa AS HPI_SA,h.index_nsa AS HPI_NSA,
       m.P90DL_pct AS Mortgage_90PlusDelinq_pct,
       m.PFORECL_pct AS ForeclosureRelated_pct,
       nxt.index_sa AS TARGET_NextQ_HPI_SA
FROM dbo.HPI_State h
JOIN dbo.Mortgage_Risk m ON m.State=h.state AND m.PERIOD=h.PERIOD
JOIN dbo.DimQuarter q ON q.PERIOD=h.PERIOD
LEFT JOIN dbo.DimQuarter q2 ON q2.QuarterStart=DATEADD(quarter,1,q.QuarterStart)
LEFT JOIN dbo.HPI_State nxt ON nxt.state=h.state AND nxt.PERIOD=q2.PERIOD;
GO