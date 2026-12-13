import argparse
import re
from pathlib import Path
from urllib.parse import urljoin, urlparse
import requests
from bs4 import BeautifulSoup
import pandas as pd

BASE = Path(__file__).resolve().parent
URL = "https://knu.ua/ua/#news"

def collect(html, url, keywords=()):
    soup = BeautifulSoup(html, "html.parser")
    host = urlparse(url).netloc
    rows = []
    seen = set()
    for a in soup.select("a[href]"):
        link = urljoin(url, a["href"])
        path = urlparse(link).path.rstrip("/")
        if urlparse(link).netloc != host or not re.fullmatch(r"/news/\d+", path):
            continue
        title = " ".join(a.stripped_strings)
        title = re.sub(r"^\d+\s+\d{2}\.\d{2}\.\d{4}\s+", "", title)
        title = re.sub(r"\s*читати повністю$", "", title, flags=re.I).strip()
        if len(title) < 12 or title.casefold() in ("читати повністю", "детальніше"):
            continue
        if link in seen:
            continue
        if keywords and not any(word.casefold() in title.casefold() for word in keywords):
            continue
        seen.add(link)
        rows.append({"Title": title, "URL": link})
    return rows

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--keyword", nargs="*", default=[])
    args = parser.parse_args()
    response = requests.get(URL, headers={"User-Agent": "Mozilla/5.0"}, timeout=30)
    response.raise_for_status()
    rows = collect(response.content, response.url, args.keyword)
    if not rows and not args.keyword:
        raise RuntimeError("No news found; check the page structure.")
    pd.DataFrame(rows, columns=["Title", "URL"]).to_csv(
        BASE / "news_titles.csv", index=False, encoding="utf-8-sig")
    print("Headlines:", len(rows))

if __name__ == "__main__":
    main()
