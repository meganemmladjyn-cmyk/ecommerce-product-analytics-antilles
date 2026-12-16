# Import des bibliothèques
import pandas as pd
import plotly.express as px
import streamlit as st

# Configuration de la page et des couleurs
st.set_page_config(page_title="E-commerce Product Analytics", layout="wide")
ACCENT = "#E07A5F"
MUTED = "#CBB8A6"
LAGOON = "#2A9D8F"


# Chargement d'un agrégat exporté depuis PostgreSQL
@st.cache_data
def load(name):
    return pd.read_csv(f"data/processed/{name}.csv")


# Mise en forme commune à tous les graphiques
def style(fig, height=340):
    fig.update_layout(
        height=height,
        margin=dict(l=10, r=10, t=40, b=10),
        showlegend=False,
        xaxis_title=None,
        yaxis_title=None,
        font=dict(family="DM Sans, sans-serif", size=13, color="#2B2321"),
        title_font=dict(family="Playfair Display, serif", size=16),
        paper_bgcolor="rgba(0,0,0,0)",
        plot_bgcolor="rgba(0,0,0,0)",
    )
    return fig


funnel = load("funnel_global")
categories = load("funnel_by_category")
brands = load("funnel_by_brand")
removals = load("cart_removals")
timing = load("time_to_purchase")
repurchase = load("repurchase")
churn = load("churn")
segments = load("dormant_segments")
daily = load("daily_activity")

# En-tête du dashboard
st.title("Where do shoppers drop off, and do they return?")
st.caption("Fictional Antilles cosmetics shop · 20.7M real events, Oct 2019 to Feb 2020 (REES46 data)")

# Indicateurs clés
col1, col2, col3, col4 = st.columns(4)
col1.metric("Visitors", f"{funnel['total_user_view'].iloc[0]:,}")
col2.metric("View → cart", f"{funnel['view_rate_price_cart'].iloc[0]} %")
col3.metric("Cart → purchase", f"{funnel['cart_to_purchase_rate'].iloc[0]} %")
col4.metric("Repeat buyers", f"{repurchase['repeat_rate'].iloc[0]} %")

tab_conv, tab_ret = st.tabs(["Conversion", "Retention"])

# Onglet 1 : conversion
with tab_conv:
    # Funnel global
    st.subheader("Three visitors in four never add a product to cart")
    stages = pd.DataFrame({
        "stage": ["Viewed a product", "Added to cart", "Purchased"],
        "users": [
            funnel["total_user_view"].iloc[0],
            funnel["total_user_cart"].iloc[0],
            funnel["total_user_purchase"].iloc[0],
        ],
    })
    fig_funnel = px.funnel(stages, x="users", y="stage", color_discrete_sequence=[ACCENT])
    fig_funnel.update_traces(texttemplate="%{x:,}")
    st.plotly_chart(style(fig_funnel, 300))

    # Passage au panier par catégorie et par marque
    st.subheader("The leak is concentrated on a few high-traffic categories and brands")
    st.caption("In coral: below 20% view → cart for categories, below 30% for brands.")
    left, right = st.columns(2)

    categories["category"] = "Category …" + categories["category_id"].astype(str).str[-6:]
    categories["weak"] = categories["view_to_cart_rate"] < 20
    fig_cat = px.bar(
        categories.sort_values("view_to_cart_rate"),
        x="view_to_cart_rate", y="category", orientation="h", text="view_to_cart_rate",
        color="weak", color_discrete_map={True: ACCENT, False: MUTED},
        hover_data=["category_id", "viewers"], title="View → cart rate (%), top 10 categories",
    )
    fig_cat.update_traces(texttemplate="%{text} %")
    left.plotly_chart(style(fig_cat, 380))

    brands["brand"] = brands["brand"].str.capitalize()
    brands["weak"] = brands["view_to_cart_rate"] < 30
    fig_brand = px.bar(
        brands.sort_values("view_to_cart_rate"),
        x="view_to_cart_rate", y="brand", orientation="h", text="view_to_cart_rate",
        color="weak", color_discrete_map={True: ACCENT, False: MUTED},
        hover_data=["viewers"], title="View → cart rate (%), top 10 brands",
    )
    fig_brand.update_traces(texttemplate="%{text} %")
    right.plotly_chart(style(fig_brand, 380))

    # Retrait de panier
    st.subheader("A cart removal is almost 4x more frequent in abandoned carts")
    removal_rates = pd.DataFrame({
        "outcome": ["Abandoned carts", "Purchased carts"],
        "rate": [removals["removal_rate_unconverted"].iloc[0], removals["removal_rate_converted"].iloc[0]],
    })
    fig_rem = px.bar(
        removal_rates, x="rate", y="outcome", orientation="h", text="rate",
        color="outcome", color_discrete_map={"Abandoned carts": ACCENT, "Purchased carts": MUTED},
        title="Share of carts with at least one removal (%)",
    )
    fig_rem.update_traces(texttemplate="%{text} %")
    st.plotly_chart(style(fig_rem, 220))

# Onglet 2 : rétention
with tab_ret:
    # Rythme d'achat et de réachat
    st.subheader("Two buying rhythms, and a short repurchase window")
    t1, t2, t3, t4 = st.columns(4)
    t1.metric("Median time to 1st purchase", f"{timing['median_hours_to_purchase'].iloc[0]} h")
    t2.metric("Slowest 25% take more than", f"{timing['p75_hours_to_purchase'].iloc[0] / 24:.0f} days")
    t3.metric("Median sessions before buying", f"{timing['median_sessions_to_purchase'].iloc[0]:.0f}")
    t4.metric("Median days to 2nd order", f"{repurchase['median_days_to_second_order'].iloc[0]} days")

    left, right = st.columns(2)

    # Clients perdus par mois d'acquisition
    churn["month"] = pd.to_datetime(churn["month_order_time"], utc=True).dt.strftime("%b %Y")
    churn["promo"] = churn["month"] == "Nov 2019"
    fig_churn = px.bar(
        churn, x="month", y="lost_rate", text="lost_rate",
        color="promo", color_discrete_map={True: ACCENT, False: MUTED},
        title="Customers lost 60 days after their 1st order (%)",
        category_orders={"month": ["Oct 2019", "Nov 2019", "Dec 2019"]},
    )
    fig_churn.update_traces(texttemplate="%{text} %")
    left.subheader("The November promo recruited most, but retained less")
    left.plotly_chart(style(fig_churn))

    # Segments de clients au 29 février 2020
    labels = {
        "active": "Active",
        "dormant_reactivable": "Dormant, still visiting",
        "dormant_inactive": "Dormant, inactive",
    }
    segments["label"] = segments["segment"].map(labels)
    segments["target"] = segments["segment"] == "dormant_reactivable"
    fig_seg = px.bar(
        segments, x="total_buyer", y="label", orientation="h", text="segment_share",
        color="target", color_discrete_map={True: ACCENT, False: MUTED},
        title="Buyers by status on 29 Feb 2020",
    )
    fig_seg.update_traces(texttemplate="%{text} %")
    right.subheader("7,864 dormant customers still visit the shop")
    right.plotly_chart(style(fig_seg))

    # Activité quotidienne et fenêtre promotionnelle
    st.subheader("Daily activity peaks during the late-November promo window")
    daily["date"] = pd.to_datetime(daily["date_evenement"])
    daily = daily.sort_values("date")
    fig_daily = px.line(daily, x="date", y="total_evenement", color_discrete_sequence=[LAGOON],
                        title="Events per day")
    fig_daily.add_vrect(x0="2019-11-21", x1="2019-11-30", fillcolor=ACCENT, opacity=0.2,
                        annotation_text="Promo window")
    st.plotly_chart(style(fig_daily, 320))

# Pied de page : source et limites
st.divider()
st.caption(
    "Data: eCommerce Events History in Cosmetics Shop (Kaggle, mkechinov), collected by the Open CDP project of "
    "REES46 Marketing Platform. The client is fictional. Timestamps are UTC. No traffic source in the data."
)