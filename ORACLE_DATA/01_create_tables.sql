-- =====================================================================
-- 01_create_tables.sql  -  star schema (4 dimensions + 1 fact table) + flat view
-- Run with the sales_user connection (F5 = Run Script). Safe to re-run: it drops old tables first.
-- Then run 01b_load_data.sql to fill the tables.
-- =====================================================================

BEGIN
  FOR t IN (SELECT table_name FROM user_tables
            WHERE table_name IN ('FACT_SALES','DIM_CUSTOMER','DIM_PRODUCT','DIM_LOCATION','DIM_DATE')) LOOP
    EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' CASCADE CONSTRAINTS PURGE';
  END LOOP;
END;
/

CREATE TABLE DIM_PRODUCT (
  Product_ID    NUMBER(4)      CONSTRAINT pk_dim_product PRIMARY KEY,
  Product_Name  VARCHAR2(50)   NOT NULL,
  Category      VARCHAR2(30)   NOT NULL
);

CREATE TABLE DIM_LOCATION (
  Location_ID   NUMBER(4)      CONSTRAINT pk_dim_location PRIMARY KEY,
  Region        VARCHAR2(10)   NOT NULL CONSTRAINT ck_region CHECK (Region IN ('North','South','East','West')),
  State         VARCHAR2(40)   NOT NULL,
  City          VARCHAR2(40)   NOT NULL
);

CREATE TABLE DIM_CUSTOMER (
  Customer_ID   VARCHAR2(12)   CONSTRAINT pk_dim_customer PRIMARY KEY,
  Gender        VARCHAR2(6)    CONSTRAINT ck_gender CHECK (Gender IN ('Male','Female')),
  Age           NUMBER(3),
  Income        NUMBER(12,2)
);

CREATE TABLE DIM_DATE (
  Date_ID       NUMBER(8)      CONSTRAINT pk_dim_date PRIMARY KEY,   -- yyyymmdd
  Full_Date     DATE           NOT NULL,
  Cal_Year      NUMBER(4)      NOT NULL,
  Quarter_Num   NUMBER(1)      NOT NULL,
  Month_Num     NUMBER(2)      NOT NULL,
  Month_Name    VARCHAR2(3)    NOT NULL,
  Year_Month    VARCHAR2(7)    NOT NULL,                              -- 2024-03
  Day_Name      VARCHAR2(3)    NOT NULL,
  Is_Weekend    VARCHAR2(3)    NOT NULL
);

CREATE TABLE FACT_SALES (
  Transaction_ID     VARCHAR2(12)  CONSTRAINT pk_fact_sales PRIMARY KEY,
  Customer_ID        VARCHAR2(12)  NOT NULL CONSTRAINT fk_fs_customer REFERENCES DIM_CUSTOMER (Customer_ID),
  Product_ID         NUMBER(4)     NOT NULL CONSTRAINT fk_fs_product  REFERENCES DIM_PRODUCT  (Product_ID),
  Location_ID        NUMBER(4)     NOT NULL CONSTRAINT fk_fs_location REFERENCES DIM_LOCATION (Location_ID),
  Date_ID            NUMBER(8)     NOT NULL CONSTRAINT fk_fs_date     REFERENCES DIM_DATE     (Date_ID),
  Delivery_Date      DATE,
  Customer_Segment   VARCHAR2(20),
  Quantity           NUMBER(3)     NOT NULL CONSTRAINT ck_qty CHECK (Quantity > 0),
  Unit_Price         NUMBER(12,2)  NOT NULL CONSTRAINT ck_price CHECK (Unit_Price > 0),
  Discount           NUMBER(4,2)   CONSTRAINT ck_disc CHECK (Discount BETWEEN 0 AND 0.5),
  Sales              NUMBER(14,2)  NOT NULL CONSTRAINT ck_sales CHECK (Sales > 0),
  Cost               NUMBER(14,2)  NOT NULL,
  Profit             NUMBER(14,2)  NOT NULL,
  Payment_Method     VARCHAR2(20),
  Delivery_Mode      VARCHAR2(15),
  Customer_Rating    NUMBER(1),
  Satisfaction_Level VARCHAR2(10),
  Returned           VARCHAR2(3)   CONSTRAINT ck_returned CHECK (Returned IN ('Yes','No')),
  Delivery_Days      NUMBER(3)
);

CREATE INDEX ix_fs_product  ON FACT_SALES (Product_ID);
CREATE INDEX ix_fs_location ON FACT_SALES (Location_ID);
CREATE INDEX ix_fs_date     ON FACT_SALES (Date_ID);
CREATE INDEX ix_fs_customer ON FACT_SALES (Customer_ID);

-- ---- one flat view for Power BI / ad-hoc analysis ----
CREATE OR REPLACE VIEW vw_sales_detail AS
SELECT f.Transaction_ID, od.Full_Date AS Order_Date, f.Delivery_Date, f.Delivery_Mode, f.Delivery_Days,
       c.Customer_ID, c.Gender, c.Age, f.Customer_Segment,
       l.Region, l.State, l.City,
       p.Product_ID, p.Category, p.Product_Name,
       f.Quantity, f.Unit_Price, f.Discount, f.Sales, f.Cost, f.Profit,
       f.Payment_Method, f.Customer_Rating, f.Satisfaction_Level, f.Returned,
       od.Cal_Year, od.Quarter_Num, od.Month_Num, od.Month_Name, od.Year_Month
FROM   FACT_SALES   f
JOIN   DIM_CUSTOMER c  ON c.Customer_ID = f.Customer_ID
JOIN   DIM_PRODUCT  p  ON p.Product_ID  = f.Product_ID
JOIN   DIM_LOCATION l  ON l.Location_ID = f.Location_ID
JOIN   DIM_DATE     od ON od.Date_ID    = f.Date_ID;

SELECT table_name FROM user_tables ORDER BY table_name;
