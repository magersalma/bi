USE US_Housing_DW;
GO
CREATE TABLE dbo.DimState (
    StateCode char(2) PRIMARY KEY,
    StateName nvarchar(80) NOT NULL
);
CREATE TABLE dbo.DimQuarter (
    PERIOD char(6) PRIMARY KEY,
    [YEAR] smallint NOT NULL,
    [QUARTER] tinyint NOT NULL,
    QuarterStart date NOT NULL UNIQUE,
    QuarterEnd date NOT NULL
);
CREATE TABLE dbo.HPI_State (
    state char(2) NOT NULL REFERENCES dbo.DimState(StateCode),
    yr smallint NOT NULL,
    qtr tinyint NOT NULL,
    index_nsa decimal(9,2) NOT NULL,
    index_sa decimal(9,2) NOT NULL,
    Warning nvarchar(160) NULL,
    PERIOD char(6) NOT NULL REFERENCES dbo.DimQuarter(PERIOD),
    PRIMARY KEY (state,PERIOD)
);
CREATE TABLE dbo.Mortgage_Risk (
    State char(2) NOT NULL REFERENCES dbo.DimState(StateCode),
    [YEAR] smallint NOT NULL,
    [QUARTER] tinyint NOT NULL,
    PERIOD char(6) NOT NULL REFERENCES dbo.DimQuarter(PERIOD),
    P90DL_pct decimal(9,2) NOT NULL,
    PFORECL_pct decimal(9,2) NOT NULL,
    PRIMARY KEY (State,PERIOD)
);
CREATE TABLE dbo.Rates_Weekly (
    observation_date date PRIMARY KEY,
    MORTGAGE30US_pct decimal(9,2) NOT NULL,
    PERIOD char(6) NOT NULL REFERENCES dbo.DimQuarter(PERIOD)
);