// The reader's meta line, matched as a whole rather than by substring.
//
// The bar's second line carries three facts in order: the juz' (or the two the
// page straddles, joined by a dash), the revelation place and the page. A
// finder that matched "any text in the bar" would pass through exactly the
// regression this is here to catch - a line that lost its juz', or its page,
// or turned into the old one-line title again.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Matches the whole meta line for a page, given that page's numeral.
Finder readerMetaLine({required String page}) => find.byWidgetPredicate(
      (Widget w) =>
          w is Text &&
          RegExp('^الجزء [٠-٩]+(–[٠-٩]+)? · (مكية|مدنية) · صفحة $page\$')
              .hasMatch(w.data ?? ''),
      description: 'the reader meta line ending in «صفحة $page»',
    );

/// Matches the meta line whatever the page, for the cases where the page is
/// what is being discovered rather than asserted.
Finder anyReaderMetaLine() => find.byWidgetPredicate(
      (Widget w) =>
          w is Text &&
          RegExp('^الجزء [٠-٩]+(–[٠-٩]+)? · (مكية|مدنية) · صفحة [٠-٩]+\$')
              .hasMatch(w.data ?? ''),
      description: 'the reader meta line',
    );
