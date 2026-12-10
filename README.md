# Food Delivery Data Warehouse Project

## 1. Project Overview

This project was developed for ALY6600: Data Warehousing & Querying. The goal is to build a data warehouse for a food delivery business and support business analysis through SQL queries and an interactive Power BI dashboard.

The project covers the full data pipeline, including raw data storage, data cleaning, database normalization, dimensional modeling, data transformation, data quality testing, and business reporting.

### Technologies Used

- Google BigQuery: Data storage and SQL queries
- dbt: Data transformation, snapshots, and testing
- Power BI: Data visualization and interactive reporting
- GitHub: Version control and project documentation

### Business Objectives

- Understand monthly sales trends.
- Identify high-spending customers.
- Compare sales across customer loyalty tiers.
- Support marketing and customer retention decisions.

## 2. Data Sources

The project uses five CSV files containing food delivery transaction data and related business information.

| Data Source | Description | Number of Rows |
|---|---|---:|
| customers.csv | Customer information and loyalty tiers | 200 |
| restaurants.csv | Restaurant information and cuisine types | 42 |
| menu_items.csv | Menu items, categories, and prices | 150 |
| drivers.csv | Driver information and delivery regions | 30 |
| orders.csv | Order transactions and order line details | 5,011 |

The orders dataset contains 2,600 distinct orders and 5,011 order lines.

The original data was uploaded to Google BigQuery under the following project and dataset:

- Project: `aly6600-final-project`
- Raw dataset: `Milestone1`
- Dimensional model dataset: `Milestone3`
- dbt output dataset: `Milestone3_dbt`

The raw data contains several data quality issues, including missing values, inconsistent text formats, duplicate records, and unusual quantity values. These issues were identified during data exploration and considered during the transformation process.

## 3. Dimensional Model

The dimensional model follows the Kimball approach and uses a star schema to support analytical queries.

### Business Process

The selected business process is food delivery order transactions.

### Grain

The grain of the fact table is one row per order line. Each row represents an individual menu item line within an order.

### Fact Table

The main fact table is `fct_order_sales`.

| Measure | Description | Additivity |
|---|---|---|
| quantity | Number of items ordered | Additive |
| unit_price | Price per item | Non-additive |
| line_total | Gross sales amount for an order line | Additive |
| allocated_discount | Discount value retained from the source | Non-additive |
| allocated_tip | Order-level tip allocated to order lines | Additive |

The order_id is retained as a degenerate dimension.

### Dimension Tables

The full dimensional model designed in Milestone 3 contains six dimension tables.

| Dimension | Description |
|---|---|
| dim_customer | Customer information and loyalty tiers |
| dim_restaurant | Restaurant information and cuisine types |
| dim_menu_item | Menu item information and categories |
| dim_driver | Driver information and delivery regions |
| dim_date | Calendar attributes |
| dim_order_details | Payment methods and order statuses |

### Implemented dbt Model

The current dbt pipeline implements two main mart tables:

- `dim_customer`
- `fct_order_sales`

The two tables are connected through customer_key.

```mermaid
erDiagram
    dim_customer ||--o{ fct_order_sales : customer_key
    dim_customer {
        INT64 customer_key PK
        INT64 customer_id
        STRING first_name
        STRING last_name
        STRING city
        STRING loyalty_tier
        DATE effective_date
        DATE expiration_date
        BOOL is_current
    }
    fct_order_sales {
        INT64 order_line_key PK
        INT64 customer_key FK
        INT64 order_id
        DATE order_date
        INT64 quantity
        NUMERIC line_total
        NUMERIC allocated_tip
    }
```

The remaining dimensions are part of the full dimensional design but are not implemented as dbt mart models in the current pipeline.

The implemented model supports customer-level sales analysis, monthly sales trends, loyalty tier comparisons, and interactive filtering in Power BI.

## 4. Slowly Changing Dimension (SCD) Decisions

Different SCD types are used to manage changes in dimension attributes.

### SCD Type 0

Type 0 attributes remain unchanged after they are created.

Examples include customer_id and signup_date. These attributes represent original customer information that should remain stable.

### SCD Type 1

Type 1 attributes are updated by replacing their previous values.

For the customer dimension, Type 1 attributes include:

- first_name
- last_name
- email

These attributes are treated as current customer information. Historical values are not required for the current business analysis.

### SCD Type 2

Type 2 attributes maintain historical records when their values change.

For the customer dimension, Type 2 attributes include:

- city
- state
- zip
- loyalty_tier

The dbt snapshot `snap_customers` uses the check strategy to detect changes in these four attributes.

The customer dimension uses the following fields to manage historical records:

| Field | Purpose |
|---|---|
| customer_key | Surrogate key for each customer version |
| customer_id | Original customer identifier |
| effective_date | Start date of the customer version |
| expiration_date | End date of the customer version |
| is_current | Indicates whether the version is current |

The effective date is inclusive, and the expiration date is exclusive. Current records use 9999-12-31 as their expiration date.

The fact table connects to the appropriate customer version based on customer_id and order_date during the transformation process.

This design allows historical orders to retain their original customer attributes when new customer versions are created.

The initial snapshot contains 200 customer records. Historical changes have not yet been tested with updated source data.

## 5. dbt Pipeline and DAG

The dbt pipeline transforms raw BigQuery tables into analytical fact and dimension tables.

### Repository Structure

```text
food-delivery-dbt/
├── dbt_project.yml
├── README.md
├── models/
│   └── example/
│       ├── staging/
│       │   ├── sources.yml
│       │   ├── stg_customers.sql
│       │   ├── stg_orders.sql
│       │   └── stg_restaurants.sql
│       ├── intermediate/
│       │   └── int_order_lines.sql
│       └── marts/
│           ├── dim_customer.sql
│           ├── fct_order_sales.sql
│           └── schema.yml
├── snapshots/
│   └── snap_customers.sql
└── tests/
    ├── schema.yml
    └── test_tip_allocation.sql
```

### Staging Layer

The staging layer prepares raw data for further transformation.

| Model | Purpose |
|---|---|
| stg_customers | Standardizes customer information and data types |
| stg_orders | Standardizes order information, payment methods, and order statuses |
| stg_restaurants | Standardizes restaurant information and data types |

Text values are cleaned using functions such as TRIM, LOWER, and UPPER where appropriate.

Missing or empty payment methods and order statuses are replaced with unknown.

### Intermediate Layer

The `int_order_lines` model prepares order-level and order-line measures.

Its main responsibilities include:

- Calculating total sales for each order.
- Identifying the original order-level tip.
- Allocating tips across order lines based on their sales amounts.
- Using equal allocation when the order total is zero or negative.
- Retaining the original discount values because their exact meaning is uncertain.
- Preparing order dates for dimensional joins.

### Snapshot Layer

The `snap_customers` snapshot tracks changes in customer location and loyalty tier using the SCD Type 2 approach.

It uses customer_id as the unique key and the check strategy to identify changes.

### Mart Layer

The mart layer contains the final tables used for analytical queries and Power BI.

| Model | Purpose |
|---|---|
| dim_customer | Stores customer information and historical customer versions |
| fct_order_sales | Stores order-line transactions and connects them to customer versions |

The staging and intermediate models are implemented as views. The mart models are implemented as tables.

### dbt DAG

The following diagram shows the dependencies between the raw data, dbt models, snapshot, and Power BI dashboard.

```mermaid
flowchart TD
    A[Raw Customers] --> B[stg_customers]
    C[Raw Orders] --> D[stg_orders]
    E[Raw Restaurants] --> F[stg_restaurants]

    B --> G[snap_customers]
    B --> H[dim_customer]
    G --> H
    D --> H

    D --> I[int_order_lines]
    I --> J[fct_order_sales]
    H --> J

    H --> K[Power BI Dashboard]
    J --> K
```

The restaurant staging model is prepared for future expansion but is not connected to the current mart models.

The menu_items and drivers source tables are declared in sources.yml but are not used in the current dbt transformation pipeline.

## 6. Testing Strategy

Data quality tests are used to check the reliability of the transformed data.

The project includes 15 generic dbt tests and one custom SQL test.

### Generic Tests

| Table | Column | Test |
|---|---|---|
| dim_customer | customer_key | unique, not_null |
| dim_customer | customer_id | not_null |
| dim_customer | effective_date | not_null |
| dim_customer | expiration_date | not_null |
| dim_customer | is_current | not_null |
| fct_order_sales | order_line_key | unique, not_null |
| fct_order_sales | order_id | not_null |
| fct_order_sales | customer_key | not_null, relationships |
| fct_order_sales | order_status | not_null, accepted_values |
| fct_order_sales | payment_method | not_null, accepted_values |

The relationships test checks that customer keys in the fact table exist in the customer dimension.

The accepted values for order_status are:

- delivered
- cancelled
- unknown

The accepted values for payment_method are:

- card
- paypal
- apple_pay
- unknown

### Custom Test

The `test_tip_allocation.sql` test checks whether the total allocated tip across order lines matches the original order-level tip.

This test helps prevent double counting when order-level tips are allocated to individual order lines.

### Test Results

During Milestone 3, all 16 dbt tests passed successfully.

| Test Category | Passed | Failed |
|---|---:|---:|
| Generic tests | 15 | 0 |
| Custom tests | 1 | 0 |
| Total | 16 | 0 |

Tests can be executed using:

```bash
dbt test
```

These results confirm that the tested data met the defined quality rules during the Milestone 3 run. However, passing these tests does not guarantee that all possible data quality issues have been resolved.

## 7. Power BI Dashboard

The Power BI dashboard was developed in Milestone 4 using the dimensional model created in Milestone 3.

### Data Connection

Power BI connects to Google BigQuery and imports the following tables from the Milestone3_dbt dataset:

- dim_customer
- fct_order_sales

The two tables have a many-to-one relationship through customer_key, with a single filter direction from the customer dimension to the fact table.

The dashboard uses the transformed dimensional tables instead of the original raw tables.

### Dashboard Components

The dashboard is titled Food Delivery Sales and Customer Performance Dashboard.

| Component | Visualization | Business Question |
|---|---|---|
| Monthly Sales Revenue | Line chart | How does monthly sales revenue change over time? |
| Top 10 Customers by Total Spending | Bar chart | Who are the top 10 customers based on total spending? |
| Sales by Loyalty Tier | Column chart | Which customer loyalty tier generates the most sales revenue? |
| Total Sales Revenue | KPI card | What is the total sales revenue from delivered orders? |
| Loyalty Tier Filter | Slicer | How does sales performance change across customer groups? |

### DAX Measure

The following DAX measure calculates total sales revenue from delivered orders.

```dax
Total Sales Revenue =
CALCULATE(
    SUM(fct_order_sales[line_total]),
    fct_order_sales[order_status] = "delivered"
)
```

The measure represents gross sales revenue before discounts and excludes cancelled orders.

### Key Findings

- Total sales revenue is approximately $161,090.
- August 2024 has the highest monthly sales revenue, followed by October 2024.
- Ivy Vance is the highest-spending customer, followed by Jack Stone.
- Silver generates the highest total sales revenue at approximately $66,310.
- Selecting Silver in the interactive filter changes the KPI from $161.09K to $66.31K and updates all three charts.

### Business Applications

Managers can use the dashboard to identify slower sales periods, plan marketing campaigns, reward high-spending customers, and improve customer loyalty programs.

The interactive filter allows users to explore different customer groups without creating separate reports.

## 8. Assumptions and Limitations

Several assumptions were made during the design and implementation of the data warehouse. The project also has limitations that should be considered when interpreting the results.

### 8.1 Data Assumptions

- Each row in the orders dataset represents one order line.
- The line_total field represents gross sales before discounts.
- Only delivered orders are included in sales revenue calculations.
- The tip field represents an order-level amount that may appear on multiple order lines.
- The original customer dataset is used as the main source of customer information.
- Missing discount and tip values are retained instead of automatically replacing them with zero.

### 8.2 Data Quality Limitations

The original dataset contains several data quality issues.

| Issue | Treatment and Limitation |
|---|---|
| Missing values | Missing values are retained where their meaning is uncertain. |
| Inconsistent text formats | Text values are standardized during staging where appropriate. |
| Duplicate order lines | Potential duplicates are retained because the source does not provide a unique order-line identifier. |
| Unusual quantities | Some order lines have a quantity of 99. These values are retained because their accuracy cannot be confirmed. |
| Inconsistent discount values | Discount values are retained from the source because their meaning and calculation method are uncertain. |
| Inconsistent customer information | The customer source table is used as the main source of customer attributes. |

These issues may affect sales totals and other analytical results. Additional investigation would be needed before removing or correcting these records.

### 8.3 Dimensional Model Limitations

The full dimensional design contains six dimensions and one fact table. However, the current dbt pipeline implements only the customer dimension and the order sales fact table.

The remaining dimensions can be implemented in future versions of the project to support more detailed restaurant, menu item, driver, and calendar analysis.

The order_line_key is generated using ROW_NUMBER because the source data does not contain a unique order-line identifier. These generated keys may change when the fact table is rebuilt.

### 8.4 SCD Limitations

The SCD Type 2 snapshot has been implemented, but only the initial snapshot has been tested.

The initial snapshot contains 200 customer records without historical versions.

The earliest order date is used as a starting point for the initial customer records. This is an assumption because actual historical customer information is unavailable.

The model uses dates rather than timestamps for customer version matching. Multiple changes on the same day may therefore require additional handling.

Future testing should include changes to customer locations and loyalty tiers to verify that historical orders remain connected to the correct customer versions.

### 8.5 Technical Limitations

The project was developed using Google BigQuery and dbt Cloud.

BigQuery Sandbox has limitations related to table expiration and data modification operations. These limitations may affect long-term data storage and repeated snapshot execution.

The initial snapshot was created successfully, but repeated snapshot execution with updated source data has not been verified.

All 16 dbt tests passed during Milestone 3. However, additional tests are needed to detect potential duplicate transactions, overlapping SCD date ranges, and unusual business values.

### 8.6 Dashboard Limitations

The dashboard focuses on gross sales revenue rather than net revenue or profit.

Discounts, delivery costs, and restaurant commissions are not included in the main revenue measure.

February 2025 may represent an incomplete month. Its lower sales revenue should therefore be interpreted carefully.

The loyalty tier chart compares total sales revenue rather than average spending per customer. A higher total does not necessarily mean that individual customers in that group spend more.

The dashboard reflects the data available at the time of import and requires a refresh when the underlying data changes.

### 8.7 Future Improvements

- Implement the remaining dimension tables in dbt.
- Investigate potential duplicate order lines and unusual quantity values.
- Confirm the meaning of discount values.
- Test SCD Type 2 with actual customer attribute changes.
- Add tests for overlapping customer version dates.
- Develop net revenue and profitability measures when reliable cost and discount information becomes available.
- Expand the dashboard to include restaurant and delivery performance.

## 9. Setup Instructions

This section explains how to set up and run the project using Google BigQuery, dbt Core, and Power BI Desktop.

### 9.1 Prerequisites

Before running the project, make sure the following tools and resources are available:

- Git
- Python 3.11
- Google Cloud account
- Google BigQuery project
- dbt Core with the BigQuery adapter
- Power BI Desktop on Windows
- The five original CSV data files

A billing-enabled BigQuery project is recommended for repeated snapshot execution because BigQuery Sandbox has limitations on data modification operations.

### 9.2 Clone the Repository

Open a terminal and run:

```bash
git clone https://github.com/Whale3000/food-delivery-dbt.git
cd food-delivery-dbt
```

### 9.3 Install dbt

Create a Python virtual environment:

```bash
python -m venv .venv
```

Activate the environment on Windows:

```bash
.venv\Scripts\activate
```

For macOS or Linux:

```bash
source .venv/bin/activate
```

Install dbt with the BigQuery adapter:

```bash
python -m pip install dbt-bigquery
```

Check the installation:

```bash
dbt --version
```

### 9.4 Prepare BigQuery

Create a Google Cloud project or use an existing project with the BigQuery API enabled.

Create the following datasets in the US multi-region:

- Milestone1
- Milestone3_dbt

The Milestone1 dataset stores the raw data.

The Milestone3_dbt dataset stores the staging views, intermediate views, snapshot, and final mart tables.

The separate Milestone3 dataset used for the original dimensional design is not required to run the current dbt pipeline.

### 9.5 Load the Raw Data

Obtain the original five CSV files before running the pipeline.

Upload each CSV file to the Milestone1 dataset in BigQuery.

| CSV File | BigQuery Table |
|---|---|
| customers.csv | customers |
| restaurants.csv | restaurants |
| menu_items.csv | menu_items |
| drivers.csv | drivers |
| orders.csv | orders |

For each file:

1. Open the Milestone1 dataset in BigQuery.
2. Click Create table.
3. Select Upload as the source.
4. Select the CSV file.
5. Enter the corresponding table name.
6. Select CSV as the file format.
7. Enable schema auto-detection.
8. Skip the first row if it contains column names.
9. Click Create table.

Check that the column names and data types match the source files and the requirements of the staging SQL models.

Verify the expected row counts:

| Table | Expected Rows |
|---|---:|
| customers | 200 |
| restaurants | 42 |
| menu_items | 150 |
| drivers | 30 |
| orders | 5011 |

The original CSV files are required external inputs unless they are included in the repository. The pipeline cannot be reproduced without access to these files or equivalent source tables.

### 9.6 Configure BigQuery Authentication

Create a service account in Google Cloud and grant the following roles where appropriate:

- BigQuery Data Editor
- BigQuery Job User
- BigQuery Read Session User

The service account must have permission to read the raw dataset and create or update objects in the output dataset.

Create a service account JSON key if permitted by the Google Cloud organization.

Store the JSON key securely outside the Git repository.

Never upload authentication keys or other credentials to GitHub.

### 9.7 Configure the dbt Profile

Create a file named profiles.yml in the local dbt configuration directory.

Windows:

```text
C:\Users\<username>\.dbt\profiles.yml
```

macOS or Linux:

```text
~/.dbt/profiles.yml
```

Use the following configuration:

```yaml
default:
  target: dev
  outputs:
    dev:
      type: bigquery
      method: service-account
      project: YOUR_GCP_PROJECT_ID
      dataset: Milestone3_dbt
      location: US
      keyfile: /path/to/service-account.json
      threads: 4
```

Replace YOUR_GCP_PROJECT_ID with your actual Google Cloud project ID.

Replace the keyfile value with the full local path to your service account JSON file.

The profile name is default because dbt_project.yml uses default as its profile.

### 9.8 Update the Source Configuration

Open the following file:

```text
models/example/staging/sources.yml
```

Find the database configuration:

```yaml
database: aly6600-final-project
schema: Milestone1
```

Replace aly6600-final-project with your own Google Cloud project ID if you are using a different project.

Keep Milestone1 as the schema name unless you created the raw dataset under a different name.

### 9.9 Check the Connection

From the repository root, run:

```bash
dbt debug
```

Make sure the database connection test passes before continuing.

If the connection fails, check the project ID, dataset location, authentication file, and service account permissions.

### 9.10 Run the dbt Pipeline

Run the staging models first:

```bash
dbt run --select stg_customers stg_orders stg_restaurants
```

Create or update the customer snapshot:

```bash
dbt snapshot --select snap_customers
```

Run the intermediate and mart models:

```bash
dbt run --select int_order_lines dim_customer fct_order_sales
```

The snapshot must exist before dim_customer can be created.

After successful execution, the Milestone3_dbt dataset should contain the following objects:

| Object | Type |
|---|---|
| stg_customers | View |
| stg_orders | View |
| stg_restaurants | View |
| int_order_lines | View |
| snap_customers | Table |
| dim_customer | Table |
| fct_order_sales | Table |

The initial customer snapshot and customer dimension should contain 200 records when using the original dataset.

The fact table is expected to contain 5011 order lines.

### 9.11 Run Data Quality Tests

Run:

```bash
dbt test
```

The original Milestone 3 execution passed all 16 tests.

Expected result:

```text
PASS=16 WARN=0 ERROR=0 SKIP=0 TOTAL=16
```

Investigate any failed tests before using the transformed data for reporting.

### 9.12 Generate dbt Documentation and DAG

Run:

```bash
dbt docs generate
dbt docs serve
```

Open the generated documentation in a web browser.

The documentation provides model information, column descriptions where available, test information, and the lineage graph showing model dependencies.

### 9.13 Validate the Sales Revenue

Run the following SQL query in BigQuery:

```sql
SELECT
    ROUND(SUM(line_total), 2) AS total_sales_revenue
FROM
    `YOUR_GCP_PROJECT_ID.Milestone3_dbt.fct_order_sales`
WHERE
    order_status = 'delivered';
```

Replace YOUR_GCP_PROJECT_ID with your actual project ID.

The expected total sales revenue for the original dataset is approximately $161092.46.

### 9.14 Recreate the Power BI Dashboard

Open Power BI Desktop.

1. Select Get Data.
2. Select Google BigQuery.
3. Sign in using a Google account with access to the BigQuery project.
4. Select the Milestone3_dbt dataset.
5. Import dim_customer and fct_order_sales.
6. Open Model view.
7. Connect fct_order_sales[customer_key] to dim_customer[customer_key].
8. Set the relationship to many-to-one with a single filter direction from the customer dimension to the fact table.

Create the Total Sales Revenue measure:

```dax
Total Sales Revenue =
CALCULATE(
    SUM(fct_order_sales[line_total]),
    fct_order_sales[order_status] = "delivered"
)
```

Create a calculated column in fct_order_sales:

```dax
Year Month =
FORMAT(fct_order_sales[order_date], "yyyy-MM", "en-US")
```

Create a calculated column in dim_customer:

```dax
Customer Name =
dim_customer[first_name] & " " &
dim_customer[last_name] & " (" &
FORMAT(dim_customer[customer_id], "0") & ")"
```

Create the following visuals:

| Visual | Fields |
|---|---|
| Card | Total Sales Revenue |
| Line chart | Year Month, Total Sales Revenue |
| Clustered bar chart | Customer Name, Total Sales Revenue |
| Clustered column chart | loyalty_tier, Total Sales Revenue |
| Slicer | loyalty_tier |

Sort the monthly sales chart by Year Month in ascending order.

Apply a Top N filter to the customer bar chart. Select the top 10 customers by Total Sales Revenue and sort the chart in descending order.

Sort the loyalty tier chart by Total Sales Revenue in descending order.

Test the interactive filter by selecting Silver. The total sales revenue should change from approximately $161.09K to $66.31K when using the original dataset.

Save the Power BI report as a .pbix file.

### 9.15 Refresh the Pipeline

When new source data becomes available:

1. Update the raw BigQuery tables.
2. Run the staging models.
3. Run the customer snapshot.
4. Run the intermediate and mart models.
5. Run all dbt tests.
6. Refresh the Power BI dashboard.

Do not delete the existing snapshot table during a normal refresh because it contains customer history.

Repeated snapshot execution requires support for the necessary BigQuery data modification operations.

### 9.16 Reproducibility Notes

The original pipeline was executed successfully using dbt Cloud during Milestone 3.

The local dbt Core setup instructions provide an alternative way for new team members to run the project.

A complete execution from a fresh Git clone using these local setup instructions has not yet been independently verified.

Access to the original source data, valid Google Cloud credentials, compatible dbt versions, and appropriate BigQuery permissions is required.

## 10. Author

Yi Sun

ALY6600: Data Warehousing & Querying

Food Delivery Data Warehouse Final Project
