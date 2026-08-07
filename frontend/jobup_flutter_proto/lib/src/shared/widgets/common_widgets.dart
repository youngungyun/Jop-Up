import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle({
    super.key,
    required this.kicker,
    required this.title,
    this.alignEnd = false,
  });

  final String kicker;
  final String title;

  /// 오른쪽 정렬 여부. 기본은 왼쪽 정렬(기존 사용처 유지).
  final bool alignEnd;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: alignEnd
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start,
    children: [
      Text(
        kicker,
        textAlign: alignEnd ? TextAlign.right : TextAlign.left,
        // 공용 위젯이라 강조색을 상수로 박으면 구인자 화면에도 구직자
        // 파랑이 나온다. 역할별 색은 테마에서 받는다.
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w800,
        ),
      ),
      WordWrapText(
        title,
        textAlign: alignEnd ? TextAlign.right : null,
        style: Theme.of(context).textTheme.titleLarge,
      ),
    ],
  );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: Theme.of(context).colorScheme.primary,
        fontSize: 12,
        fontWeight: FontWeight.w900,
      ),
    ),
  );
}

/// 짧은 단어가 중간에서 잘리지 않게 다듬은 문자열을 돌려준다.
///
/// 유니코드 규칙상 한글은 아무 글자 사이에서나 줄을 바꿀 수 있어서, Flutter도
/// '6번로 12'를 '…6번' / '로 12'로 끊는다. 글자 사이에 word joiner(U+2060)를
/// 끼우면 그 자리에서는 줄이 안 바뀐다. 공백은 그대로 두므로 줄바꿈은 단어
/// 사이에서만 일어난다.
///
/// 긴 낱말까지 묶으면 좁은 칸에서 아예 못 넘어가 넘쳐흐르므로, 잘렸을 때
/// 특히 어색한 짧은 낱말만 묶는다.
String keepWordsWhole(String text, {int maxWordLength = 8}) {
  // U+2060 WORD JOINER. 눈에 보이지 않는 글자라 소스에 그대로 넣으면 편집
  // 중에 지워져도 알아채기 어렵다. 코드포인트로 만든다.
  final joiner = String.fromCharCode(0x2060);
  // 줄바꿈도 낱말의 경계다. 줄을 먼저 나누지 않으면 '9시간\n전남광주…'가 한
  // 덩어리로 잡혀 길이 제한에 걸리고, 정작 묶여야 할 짧은 낱말이 그냥 지나간다.
  return text
      .split('\n')
      .map(
        (line) => line
            .split(' ')
            .map((word) {
              final letters = word.characters;
              if (letters.length > maxWordLength) return word;
              return letters.join(joiner);
            })
            .join(' '),
      )
      .join('\n');
}

/// 짧은 단어가 줄 끝에서 잘리지 않는 텍스트.
///
/// [Text] 한 개를 그대로 쓰므로 띄어쓰기 폭과 줄 간격이 일반 문장과 같다.
/// 화면에 보이는 글자에는 보이지 않는 joiner가 섞이므로, 읽어 주는 기기에는
/// 원문을 따로 전달한다.
///
/// 주의: 실제로 그려지는 문자열에 joiner가 들어가므로 위젯 테스트에서
/// `find.text('원문')`으로는 찾히지 않는다. 원문으로 찾아야 한다면
/// `find.bySemanticsLabel` 또는 위젯 자체를 찾는 finder를 쓴다.
/// 그래서 한 줄에 들어가는 짧은 제목까지 이 위젯으로 바꾸지는 않는다 —
/// 얻는 것 없이 문자열 매칭만 어려워진다.
class WordWrapText extends StatelessWidget {
  const WordWrapText(this.text, {super.key, this.style, this.textAlign});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Semantics(
    label: text,
    excludeSemantics: true,
    child: Text(keepWordsWhole(text), style: style, textAlign: textAlign),
  );
}

class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key}) : valueSpans = null;

  /// 값의 일부만 색을 달리해야 할 때 쓴다(예: 모집 현황에서 남은 자리만
  /// 급함 색으로). 줄바꿈 처리는 조각마다 똑같이 적용된다.
  const InfoRow.rich(this.label, this.valueSpans, {super.key}) : value = null;

  final String label;
  final String? value;
  final List<TextSpan>? valueSpans;

  static const _valueStyle = TextStyle(color: ink, fontWeight: FontWeight.w800);

  /// 라벨 칸의 기준 너비. 실제 너비는 글자 배율에 따라 늘어난다.
  static const _labelWidth = 76.0;

  /// 배율이 올라가도 값이 설 자리를 남기기 위한 상한.
  static const _maxLabelWidth = 132.0;

  @override
  Widget build(BuildContext context) {
    // 글자는 배율을 타는데 칸 너비만 고정이면, '모집 현황'처럼 네 글자짜리
    // 라벨이 칸을 꽉 채워 값과 붙어 버린다. 그러면 "모집 현황 정원 2명"이
    // 한 문장처럼 읽힌다. 칸도 글자와 같이 늘린다.
    final labelWidth = MediaQuery.textScalerOf(
      context,
    ).scale(_labelWidth).clamp(_labelWidth, _maxLabelWidth);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 라벨은 '무엇에 대한 값인지'를 알려주는 안내이고, 정작 읽어야 할 건
          // 값이다. 둘 다 w700이면 무게가 같아 어디까지가 라벨인지 한눈에
          // 안 들어온다. 라벨은 가늘고 흐리게, 값은 굵고 진하게 벌린다.
          SizedBox(
            width: labelWidth,
            child: Text(
              label,
              style: const TextStyle(color: muted, fontWeight: FontWeight.w500),
            ),
          ),
          // 라벨과 값이 맞닿지 않게 최소 간격을 둔다.
          const SizedBox(width: 12),
          Expanded(
            child: switch (valueSpans) {
              final spans? => _RichValue(spans: spans),
              null => WordWrapText(value ?? '', style: _valueStyle),
            },
          ),
        ],
      ),
    );
  }
}

class _RichValue extends StatelessWidget {
  const _RichValue({required this.spans});

  final List<TextSpan> spans;

  @override
  Widget build(BuildContext context) {
    final plain = spans.map((span) => span.text ?? '').join();
    return Semantics(
      label: plain,
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          style: InfoRow._valueStyle,
          children: [
            for (final span in spans)
              TextSpan(
                text: keepWordsWhole(span.text ?? ''),
                style: span.style,
              ),
          ],
        ),
      ),
    );
  }
}

class SimpleSchedule extends StatelessWidget {
  const SimpleSchedule({
    super.key,
    required this.day,
    required this.label,
    required this.title,
    required this.info,
  });

  final String day;
  final String label;
  final String title;
  final String info;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: Text(
          day,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: WordWrapText('$label\n$info'),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}

class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.icon,
    required this.type,
    required this.title,
    required this.text,
    this.onDismiss,
  });

  final IconData icon;
  final String type;
  final String title;
  final String text;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: Icon(icon, color: Theme.of(context).colorScheme.primary),
      ),
      trailing: onDismiss == null
          ? null
          : IconButton(
              onPressed: onDismiss,
              icon: const Icon(Icons.close),
              tooltip: '$title 알림 닫기',
            ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            type,
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          // 제목은 한 줄에 들어가는 짧은 문구라 그대로 둔다. 줄바꿈이 실제로
          // 일어나는 본문에만 낱말 보호를 건다.
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
      subtitle: WordWrapText(text),
    ),
  );
}

class Metric extends StatelessWidget {
  const Metric(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(label, style: const TextStyle(fontSize: 12, color: muted)),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
      ),
    ],
  );
}

void showAppSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}
