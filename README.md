# E-Commerce Customer Segmentation: RFM Analysis with PostgreSQL and K-Means

This project segments e-commerce customers based on their purchasing behaviour. It combines SQL-based data engineering in PostgreSQL with exploratory analysis, feature engineering, and unsupervised machine learning in Python. The goal is to identify high-value customers, recognise customers who need re-engagement, and compare a rule-based RFM segmentation with K-Means clustering.

## Key Findings

- Customers were grouped into **five behavioural segments** using K-Means on log-transformed, standardised RFM features.
- The segments are actionable: Champions combine recent activity, high frequency, and high spend, while Lost and At Risk customers have not purchased recently.
- K-Means and the SQL rule-based segmentation agree only partly (Adjusted Rand Index = 0.25; Normalised Mutual Information = 0.36). The two methods capture overlapping but different structure.

## Business Objectives

- Identify high-value customers based on purchasing behaviour.
- Measure customer recency, purchase frequency, and spending.
- Segment customers into groups that can each receive a targeted strategy.
- Identify customers who may need re-engagement.
- Compare rule-based RFM segmentation with machine-learning clustering.

## Dataset

The project uses an online retail transaction dataset covering **December 2010 to December 2011**, with 3,005 identified customers in the final RFM table. Records without a customer ID were removed during data cleaning.

| Column | Description |
|---|---|
| `InvoiceNo` | Transaction identifier |
| `StockCode` | Product identifier |
| `Description` | Product description |
| `Quantity` | Number of units purchased |
| `InvoiceDate` | Transaction date and time |
| `UnitPrice` | Price per unit |
| `CustomerID` | Customer identifier |
| `Country` | Customer's country |

## Data Architecture: Medallion Layers in PostgreSQL

- **Bronze (raw):** Source transaction data loaded into PostgreSQL with its original structure preserved.
- **Silver (cleaned):** Records with missing customer IDs removed, non-positive quantities and invalid unit prices filtered out, and transaction values validated.
- **Gold (analytical):** Dimension tables (customer, product, date), a sales fact table, and a customer-level RFM table, used by the analysis notebook.

## RFM Features

| Metric | Calculation | Meaning |
|---|---|---|
| **Recency** | Reference date minus latest purchase date | How recently the customer purchased |
| **Frequency** | Count of distinct invoices | How often the customer purchases |
| **Monetary** | Sum of quantity × unit price | How much the customer spends |

The reference date is the latest transaction date in the dataset. Two further features are derived: **customer tenure** (days from first purchase to the reference date) and **average order value (AOV)**.

### Rule-Based Segmentation (SQL)

SQL-based RFM scores assign each customer to one of five categories:

1. **Champion:** recent, frequent, high-value customers
2. **Loyal Customer:** consistent purchasing activity
3. **Potential Customer:** engaged customers with room to grow
4. **At Risk:** customers whose activity has declined
5. **Low Engagement Customer:** limited activity and low spending

## Methodology

### 1. Exploratory Data Analysis

Monetary, frequency, and AOV are heavily right-skewed. Skewness of frequency is about 10.8, monetary about 19.8, and AOV about 52.4 before transformation. A log(x + 1) transformation reduces these to about 1.6, 0.4, and 0.1 respectively.

### 2. Preprocessing

- Log transformation of frequency, monetary, and AOV.
- Outlier removal using z-scores of the log-transformed features (|z| > 3). This removed about 100 customers, so the final clustering dataset has 2,910 customers. A version with outliers retained (3,005 customers) was also clustered for comparison.
- Two scaling methods were compared: StandardScaler and RobustScaler. RobustScaler is less sensitive to extreme values.

### 3. Choosing the Number of Clusters

Elbow (WCSS) and silhouette analyses were used to examine K from 2 to 10. Both K = 3 and K = 5 were then evaluated with internal validation metrics:

| Model | Silhouette | Davies-Bouldin | Calinski-Harabasz |
|---|---|---|---|
| StandardScaling, 3 clusters | 0.344 | 1.054 | 1611.6 |
| **StandardScaling, 5 clusters (selected)** | 0.297 | 1.115 | 1407.1 |
| RobustScaling, 5 clusters | 0.296 | 1.080 | 1374.6 |
| RobustScaling, 3 clusters | 0.275 | 1.276 | 1408.4 |

Three clusters score better on every metric. Five clusters were selected anyway because the business requirement calls for five actionable customer segments, each with a distinct retention or growth strategy. Three segments would merge groups that need different treatment, such as Champions and high-spending newer customers. The statistical trade-off is acknowledged, and the segment profiles below show that the five clusters are meaningfully different from one another.

Silhouette scores between 0.27 and 0.34 indicate that the clusters overlap to some extent. This is typical of customer behaviour data, where customers rarely fall into clearly separated groups.

### 4. Clustering

K-Means (`k-means++` initialisation, `n_init=10`, `random_state=42`) was fitted on the standardised features with outliers removed.

## Results

### Segment Profiles

Cluster sizes and characteristics (StandardScaler, outliers removed, K = 5):

| Segment | Customers | Recency (days) | Avg. frequency (transformed) | Avg. monetary (transformed) | Avg. tenure (days) |
|---|---|---|---|---|---|
| Champions | 764 | 45 | 1.68 | 7.26 | 310 |
| Loyal / High-Spending Newer | 489 | 59 | 0.96 | 6.77 | 109 |
| Potential Customers | 669 | 52 | 0.82 | 5.45 | 72 |
| At Risk | 536 | 263 | 0.82 | 6.16 | n/a |
| Lost / Low Value | 452 | 251 | 0.82 | 4.99 | 281 |

| Segment | Strategy |
|---|---|
| Champions | VIP rewards, exclusive benefits, retention programmes |
| Loyal / High-Spending Newer | Repeat-purchase incentives, loyalty benefits, cross-selling |
| Potential Customers | Welcome offers, onboarding campaigns, second-purchase incentives |
| At Risk | Personalised re-engagement campaigns and targeted discounts |
| Lost / Low Value | Win-back campaigns and reactivation offers |

### SQL vs. K-Means Agreement

Comparing the two segmentations on the same customers:

- Adjusted Rand Index: **0.248**
- Normalised Mutual Information: **0.364**
- Adjusted Mutual Information: **0.363**

The two methods agree on the broad structure, such as Champions and Potential Customers, but disagree on many boundary cases. Rule-based segments are easy to explain and act on. K-Means groups customers by feature similarity and can reveal patterns that fixed thresholds miss.

### Segment Comparison Heatmap

![SQL rule-based vs K-Means segmentation heatmap]("\report\visualization\result\SQLRuleBasedvsK-MeansSegmentation.png")

*Each row shows how customers in a SQL rule-based segment are distributed across the five K-Means clusters (row percentages).*

The heatmap shows where the two methods align and where they diverge:

- **Champions** are mostly in K-Means cluster 3 (80.9%).
- **Potential Customers** are mostly in cluster 2 (89.4%).
- **At Risk** customers are concentrated in cluster 4 (49.7%), with the rest spread across clusters 0 to 3.
- **Low Engagement Customers** fall mainly into clusters 0 (37.5%) and 4 (32.2%).
- **Loyal Customers** are spread across clusters 1 (36.5%), 3 (36.2%), and 2 (23.0%).

## Technology Stack

- **Database and SQL:** PostgreSQL, CTEs, window functions, joins, aggregations, views, Medallion architecture
- **Python:** pandas, NumPy, scikit-learn, SQLAlchemy, Matplotlib, Seaborn, Plotly
- **Tools:** Jupyter Notebook, pgAdmin, Git, GitHub

## Project Structure

```text
customer-segmentation-rfm/
├── sql/
│   ├── bronze/
│   ├── silver/
│   ├── gold/
│   └── analysis/
├── notebooks/
│   └── customer_segmentation.ipynb
├── requirements.txt
├── .gitignore
└── README.md
```

## Setup

### Prerequisites

- Python 3.10 or later
- PostgreSQL with pgAdmin or another client
- Jupyter Notebook

### 1. Clone the repository

```bash
git clone https://github.com/vivek-cripto/customer-segmentation-rfm.git
cd customer-segmentation-rfm
```

### 2. Create a virtual environment and install dependencies

```bash
python -m venv venv
source venv/bin/activate        # Windows: venv\Scripts\activate
pip install -r requirements.txt
```

### 3. Set up the database

1. Create a PostgreSQL database.
2. Load the source transaction data into the Bronze layer.
3. Run the Silver scripts to clean and validate the data.
4. Run the Gold scripts to create the dimension, fact, and RFM tables.

### 4. Configure credentials

Create a `.env` file in the project root. Do not commit it to GitHub.

```text
DB_USER=your_username
DB_PASSWORD=your_password
DB_HOST=localhost
DB_PORT=5432
DB_NAME=your_database
```

### 5. Run the analysis

```bash
jupyter notebook notebooks/customer_segmentation.ipynb
```

Run the cells in order, from top to bottom.

## Future Improvements

- Build an interactive Power BI dashboard for segment monitoring.
- Automate data ingestion and transformation.
- Add customer lifetime value (CLV) modelling.
- Compare K-Means with hierarchical clustering and DBSCAN.
- Track segment movement over time.

## Author

**Vivek Rawat**

