# QuranEnc — terms and policies for re-publishing

Read on 28 December 2026 from the site's own terms panel, which opens from the
phrase «هذه الشروط والضوابط» on the home page (`https://quranenc.com/ar/home`,
anchor `#terms`; the English page carries the same panel at
`https://quranenc.com/en/home#terms`). The panel is drawn by script, so it is not
a page of its own and no `/terms` URL exists.

The conditions, verbatim:

> الشروط والسياسات
>
> يتاح تنزيل محتوى الترجمات وإعادة نشره، بالشروط والضوابط التالية:
>
> 1. عدم التعديل أو الإضافة أو الحذف على المحتوى.
> 2. الإشارة بوضوح للناشر وللمصدر (QuranEnc.com).
> 3. ذكر رقم الإصدار عند إعادة نشر الترجمة.
> 4. إفادة المصدر (QuranEnc.com) بأي ملاحظة على الترجمة.
> 5. تطوير الترجمات وفق النسخ الجديدة الصادرة من المصدر (QuranEnc.com).
> 6. عدم تضمين إعلانات لا تليق بترجمات معاني القرآن الكريم عند العرض.

English, as the site's own home page states it: "Contents of the translations
can be downloaded and re-published, subject to these Terms and Policies."

## What each condition means for this app

1. **No change, addition or deletion.** The tafsir bodies and footnotes are
   stored as published. Al-Mukhtasar's own `arabic_text` field is not stored —
   it is a different orthography from the Tanzil text the app draws the ayahs
   from — but nothing is taken from, added to or reworded in the commentary
   itself.
2. **Name the publisher and the source.** The tafsir card on the sources screen
   shows the text's name, its publisher (Tafsir Center for Quranic Studies for
   Al-Mukhtasar; the author, al-Sa'di, for his tafsir), and QuranEnc.com as the
   source, with the URL.
3. **State the version.** Shown on the same card from the database's `sources`
   table, with the retrieval date.
4. **Send them any observation.** The card now carries a link to QuranEnc's own
   contact page for a note on a tafsir.
5. **Keep up with new versions.** The app ships a snapshot with its retrieval
   date visible; a new QuranEnc version means a new dataset and a rebuild. This
   is a standing obligation on the release process, not a one-off.
6. **No unworthy advertising.** The app carries no advertising at all.

Contact page used for condition 4: `https://quranenc.com/ar/home/contact_us`.
