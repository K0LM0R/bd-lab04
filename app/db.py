import os, psycopg2, psycopg2.extras
def conn():
    return psycopg2.connect(host=os.getenv("PGHOST","/tmp/pg"), port=os.getenv("PGPORT","5433"), user=os.getenv("PGUSER","postgres"), dbname=os.getenv("PGDATABASE","hotel"))
def query(sql, params=None, fetch=True):
    with conn() as c, c.cursor(cursor_factory=psycopg2.extras.RealDictCursor) as cur:
        cur.execute(sql, params)
        return cur.fetchall() if fetch else None
