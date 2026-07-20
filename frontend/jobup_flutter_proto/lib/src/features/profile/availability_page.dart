import 'package:flutter/material.dart';

import '../../shared/widgets/common_widgets.dart';

const availabilityTimes = ['평일 오전', '평일 점심', '평일 오후', '평일 저녁', '토요일 오전', '일요일'];

const workPreferences = ['서서 하는 일', '무거운 짐 나르기', '손님 응대', '정리 · 청소'];

class AvailabilityPage extends StatefulWidget {
  const AvailabilityPage({super.key});

  @override
  State<AvailabilityPage> createState() => _AvailabilityPageState();
}

class _AvailabilityPageState extends State<AvailabilityPage> {
  final _selectedOptions = <String>{
    '평일 오전',
    '평일 점심',
    '토요일 오전',
    '서서 하는 일',
    '손님 응대',
    '정리 · 청소',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('일할 수 있는 시간')),
    body: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('언제 일할 수 있으세요?', style: Theme.of(context).textTheme.titleLarge),
          const Text('해당하는 것을 모두 눌러 주세요'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: availabilityTimes.map(_buildOptionChip).toList(),
          ),
          const SizedBox(height: 28),
          Text('이런 일은 어떠세요?', style: Theme.of(context).textTheme.titleLarge),
          const Text('괜찮은 것만 눌러 주세요'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: workPreferences.map(_buildOptionChip).toList(),
          ),
          const Spacer(),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              showAppSnackBar(context, '가능한 시간을 저장했어요.');
            },
            child: const Text('저장하기'),
          ),
        ],
      ),
    ),
  );

  Widget _buildOptionChip(String label) => FilterChip(
    label: Text(label),
    selected: _selectedOptions.contains(label),
    onSelected: (isSelected) => _setOptionSelected(label, isSelected),
  );

  void _setOptionSelected(String label, bool isSelected) {
    setState(() {
      if (isSelected) {
        _selectedOptions.add(label);
      } else {
        _selectedOptions.remove(label);
      }
    });
  }
}
