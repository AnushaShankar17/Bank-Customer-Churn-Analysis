# Bank-Customer-Churn-Analysis

A CRM analytics project using **SQL, Excel, and Power BI** to analyse customer behaviour, identify churn patterns, and highlight customer segments that may need retention attention.

## Project Overview

The project analyses banking data for **10,000 customers** across France, Germany, and Spain. The dataset is organised into seven tables and is used to explore customer demographics, product engagement, account balances, and churn behaviour.

The objective is to identify the factors associated with customer exits and present actionable insights through an interactive Power BI dashboard.

## Tools & Technologies

- **MySQL Workbench:** Data querying, analysis, joins, aggregations, and business questions.
- **Microsoft Excel:** Data checks, analysis, and charts.
- **Power BI:** Data modelling, DAX measures, customer segmentation, and interactive dashboards.

## Dataset

The dataset contains 10,000 customer records across three countries:

- France
- Germany
- Spain

It consists of seven tables:

1. CustomerInfo
2. Bank_Churn
3. Geography
4. Gender
5. ExitCustomer
6. CreditCard
7. ActiveCustomer

## Key Analysis & Findings

### 1. Overall Churn

- Total customers: **10,000**
- Exited customers: **2,037**
- Overall churn rate: **20.37%**

### 2. Regional Churn

| Country | Churn Rate |
|---|---:|
| Germany | 32.44% |
| Spain | 16.67% |
| France | 16.15% |

Germany recorded the highest churn rate among the three countries.

### 3. Customer Behaviour

- Female customers had a churn rate of **25.07%**, compared with **16.46%** for male customers.
- Customers aged 41–60 represented **31.2% of the customer base** but accounted for **60.7% of customer exits**.
- Product count showed a notable relationship with churn. Customers with three or four products had particularly high churn rates.

### 4. Customer Risk Segmentation

A rule-based risk score was developed using churn-related customer attributes to group customers into risk categories.

The analysis found that the High-risk segment represented **16.4% of customers but accounted for 43% of all exits**.

This segmentation can help prioritise customers for retention activities.

## Power BI Dashboard

The main Power BI report contains three pages:

- **Customer Demographics:** Customer distribution by age, gender, and geography.
- **Product Engagement:** Product ownership, credit card usage, and customer activity.
- **Churn Analysis:** Churn trends, customer exits, and factors associated with churn.

The dashboard includes:

- 18 visualisations across three report pages
- KPI cards
- Synced slicers for interactive filtering
- Page navigation
- Drill-through to the At-Risk Customers page

## Project Workflow

1. Explored the banking dataset and its seven tables.
2. Used SQL queries to analyse customer demographics, account balances, product engagement, and churn.
3. Performed data checks and supporting analysis in Excel.
4. Built relationships between tables in Power BI.
5. Created calculated columns and DAX measures for KPIs and customer segmentation.
6. Designed interactive dashboard pages to communicate the findings.
7. Compared dashboard results against SQL outputs for validation.

## Business Recommendations

Based on the analysis:

- Prioritise retention efforts for customers in Germany.
- Review customer experience and product fit for female customers.
- Focus on customers aged 41–60, who account for a disproportionate share of exits.
- Investigate product bundles associated with high churn.
- Use the rule-based risk segments to prioritise retention outreach.

## Skills Demonstrated

SQL | Data Cleaning | Data Analysis | Excel | Power BI | DAX | Data Modelling | Data Visualisation | Customer Segmentation | Business Insights

## Conclusion

This project demonstrates how SQL, Excel, and Power BI can be used together to turn customer data into meaningful business insights. The analysis highlights key churn patterns and provides a structured approach to identifying customers who may benefit from targeted retention efforts.
