import pandas as pd
import streamlit as st
from app import init_db, connect, search, forecast_rows

st.title("Навчальний прототип ІАС прогнозування показників")
st.caption("Синтетичні агреговані дані. Прогнози демонстраційні, не результат навченої ML-моделі.")
init_db()
query = st.text_input("Пошук джерела")
st.dataframe(pd.DataFrame(search(query),columns=["ID","Джерело","Категорія","Статус"]),hide_index=True)
with connect() as conn:
    observations = pd.read_sql_query("SELECT o.observed_on, i.name, o.value, i.unit FROM observations o JOIN indicators i ON i.indicator_id=o.indicator_id",conn)
st.subheader("Спостереження")
st.dataframe(observations,hide_index=True)
st.subheader("Кількість спостережень за показниками")
st.bar_chart(observations.groupby("name").size())
st.subheader("Контроль умовних прогнозів")
st.dataframe(pd.DataFrame(forecast_rows(),columns=["Показник","Прогноз","Поріг","Одиниця","Статус"]),hide_index=True)
