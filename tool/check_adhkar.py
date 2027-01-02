#!/usr/bin/env python3
"""Adhkar corpus invariants: the checks the app's adhkar tests rest on.

Run against a database file:  python3 tool/check_adhkar.py assets/db/iqra-adhkar.db
Exits non-zero on the first failed class, printing every failure.
"""
import sqlite3
import sys
import json

db = sys.argv[1]
con = sqlite3.connect(db)
q = lambda s, *a: con.execute(s, a).fetchall()
fails = []


def check(name, ok, detail=""):
    print(("PASS " if ok else "FAIL ") + name + (("  " + detail) if detail else ""))
    if not ok:
        fails.append(name)


# 1. counts the app and the release checks read
counts = {t: q("select count(*) from %s" % t)[0][0] for t in
          ("categories", "chapters", "chapter_categories", "adhkar",
           "repairs", "source_defects", "meta")}
print("counts:", json.dumps(counts, sort_keys=True))

# 2. ids contiguous from 1, positions contiguous from 1 inside each chapter
ids = [r[0] for r in q("select id from adhkar order by id")]
check("adhkar ids are 1..n with no gap", ids == list(range(1, len(ids) + 1)),
      "%d..%d" % (ids[0], ids[-1]))
bad_pos = q("""select chapter_id, count(*), min(position), max(position),
                      count(distinct position)
               from adhkar group by chapter_id
               having min(position) <> 1 or max(position) <> count(*)
                   or count(distinct position) <> count(*)""")
check("positions are 1..n inside every chapter", not bad_pos, str(bad_pos[:5]))

# 3. referential integrity
check("every adhkar.chapter_id exists",
      not q("""select count(*) from adhkar a left join chapters c
               on c.id = a.chapter_id where c.id is null""")[0][0])
check("every chapter_categories row points at a real chapter and category",
      not q("""select count(*) from chapter_categories cc
               left join chapters c on c.id = cc.chapter_id
               left join categories k on k.slug = cc.category_slug
               where c.id is null or k.slug is null""")[0][0])

# 4. stored item counts equal what the tables hold
check("chapters.item_count equals its adhkar count",
      not q("""select count(*) from chapters c where c.item_count <>
               (select count(*) from adhkar a where a.chapter_id = c.id)""")[0][0])
# A chapter can belong to more than one category - chapter 27, the morning and
# evening adhkar, is in both - so a plain count over the join counts its adhkar
# twice. And a dhikr says which occasions it belongs to: «both», «morning»,
# «evening», or nothing at all. The screen counts a category's adhkar the way
# this query does, so the tool has to count them the same way or it reports a
# fault the reader never sees.
PER_CATEGORY = """select cc.category_slug, count(distinct a.id) from adhkar a
                    join chapter_categories cc on cc.chapter_id = a.chapter_id
                   where a.occasion is null or a.occasion in ('not_stated', 'both')
                      or a.occasion = cc.category_slug
                   group by 1"""
_by_category = dict(q(PER_CATEGORY))
check("categories.item_count equals the count the screen shows",
      not q("""select count(*) from categories k where k.item_count <>
               (select count(distinct a.id) from adhkar a
                  join chapter_categories cc on cc.chapter_id = a.chapter_id
                 where cc.category_slug = k.slug
                   and (a.occasion is null or a.occasion in ('not_stated', 'both')
                        or a.occasion = k.slug))""")[0][0])

# 5. meta agrees with the tables
meta = dict(q("select key, value from meta"))
check("meta.items equals count(adhkar)", meta.get("items") == str(counts["adhkar"]),
      "%s vs %s" % (meta.get("items"), counts["adhkar"]))
check("meta.chapters equals count(chapters)",
      meta.get("chapters") == str(counts["chapters"]),
      "%s vs %s" % (meta.get("chapters"), counts["chapters"]))
per_cat = dict(q(PER_CATEGORY))
check("meta.category_counts equals the per-category counts",
      json.loads(meta["category_counts"]) == per_cat,
      json.dumps(per_cat, sort_keys=True))

# 6. the two columns the app's screens read
bad_occ = q("select count(*) from adhkar where occasion not in "
            "('morning','evening','both','not_stated')")[0][0]
check("occasion is one of the four values", bad_occ == 0, str(bad_occ))
bad_rep = q("select count(*) from adhkar where repeat_source not in "
            "('text','default')")[0][0]
check("repeat_source is text or default", bad_rep == 0, str(bad_rep))
check("every repeat_count is >= 1",
      q("select count(*) from adhkar where repeat_count < 1")[0][0] == 0)
check("repeat_source='text' always carries its evidence",
      q("""select count(*) from adhkar where repeat_source = 'text'
             and (repeat_evidence is null or trim(repeat_evidence) = '')""")[0][0] == 0)

# 7. text and reference present, no duplicated dhikr
check("no empty text or reference",
      q("""select count(*) from adhkar where trim(text) = ''
             or trim(reference) = ''""")[0][0] == 0)
dups = q("select text, count(*) c, group_concat(id) from adhkar group by text having c > 1")
check("no dhikr text stored twice", not dups, str(dups[:3]))

# 8. every chapter is reachable from at least one category
orphan = q("""select count(*) from chapters c where not exists
                (select 1 from chapter_categories cc where cc.chapter_id = c.id)""")[0][0]
check("every chapter belongs to at least one category", orphan == 0, str(orphan))

# 9. positions inside a category are 1..n
bad_cat_pos = q("""select category_slug, count(*), min(position), max(position)
                   from chapter_categories group by category_slug
                   having min(position) <> 1 or max(position) <> count(*)""")
check("category positions are 1..n", not bad_cat_pos, str(bad_cat_pos[:3]))

print("\n%d checks failed" % len(fails))
sys.exit(1 if fails else 0)
