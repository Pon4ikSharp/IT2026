CREATE TABLE sources (source_id INTEGER PRIMARY KEY, name TEXT NOT NULL, category TEXT NOT NULL, status TEXT NOT NULL);
CREATE TABLE indicators (indicator_id INTEGER PRIMARY KEY, name TEXT NOT NULL, unit TEXT NOT NULL, threshold REAL NOT NULL CHECK(threshold>=0));
CREATE TABLE observations (observation_id INTEGER PRIMARY KEY, source_id INTEGER NOT NULL REFERENCES sources(source_id), indicator_id INTEGER NOT NULL REFERENCES indicators(indicator_id), observed_on TEXT NOT NULL, value REAL NOT NULL CHECK(value>=0));
CREATE TABLE forecasts (forecast_id INTEGER PRIMARY KEY, indicator_id INTEGER NOT NULL REFERENCES indicators(indicator_id), forecast_on TEXT NOT NULL, predicted_value REAL NOT NULL CHECK(predicted_value>=0), method TEXT NOT NULL);
