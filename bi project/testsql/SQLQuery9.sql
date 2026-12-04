USE US_Housing_DW;
GO

-- Check Views
SELECT TOP 5 * FROM dbo.ML_State_Quarter;
SELECT TOP 5 * FROM dbo.Rates_Quarterly;

-- Check Predictions
SELECT COUNT(*) AS PredictionsRows
FROM dbo.MLPredictions;

-- Check HPI NULL values
SELECT
    COUNT(*) AS TotalRows,
    COUNT(index_sa) AS NonNullHPI,
    COUNT(*) - COUNT(index_sa) AS NullHPI
FROM dbo.HPI_State;