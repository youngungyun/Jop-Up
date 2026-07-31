import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/certificate.dart';
import 'providers/certificate_providers.dart';

/// 자격증 이미지 업로드로 이름을 자동 인식하는 기능(AI OCR)은 별도 범위라 아직
/// 붙이지 않았다. 등록은 서버가 정한 카탈로그에서 고르는 방식만 제공한다.
class CertificatePage extends ConsumerStatefulWidget {
  const CertificatePage({super.key});

  @override
  ConsumerState<CertificatePage> createState() => _CertificatePageState();
}

class _CertificatePageState extends ConsumerState<CertificatePage> {
  int? _selectedCertificationId;

  void _add() {
    final certificationId = _selectedCertificationId;
    if (certificationId == null) return;

    ref.read(certificateProvider.notifier).add(certificationId);
    setState(() => _selectedCertificationId = null);
  }

  @override
  Widget build(BuildContext context) {
    final certificatesState = ref.watch(certificateProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('자격증 · 면허')),
      body: SafeArea(
        child: certificatesState.when(
          data: (items) => _buildBody(context, items, isBusy: false),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('자격증 정보를 불러오지 못했어요.'),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => ref.invalidate(certificateProvider),
                  child: const Text('다시 시도'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    List<Certificate> items, {
    required bool isBusy,
  }) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('등록된 자격증이 없어요. 아래에서 추가해 보세요.'),
          )
        else
          ...items.map(
            (item) => Card(
              child: ListTile(
                leading: const Icon(Icons.workspace_premium_outlined),
                title: Text(item.name),
                subtitle: Text(item.verifyStatus.label),
                trailing: IconButton(
                  tooltip: '삭제',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: isBusy
                      ? null
                      : () => ref
                            .read(certificateProvider.notifier)
                            .remove(item.id),
                ),
              ),
            ),
          ),
        const SizedBox(height: 20),
        _buildCatalogPicker(context, items, isBusy: isBusy),
      ],
    );
  }

  Widget _buildCatalogPicker(
    BuildContext context,
    List<Certificate> registered, {
    required bool isBusy,
  }) {
    final catalogState = ref.watch(certificateCatalogProvider);

    return catalogState.when(
      data: (catalog) {
        // 이미 등록한 자격증은 다시 고를 수 없게 목록에서 뺀다.
        final registeredIds = registered.map((item) => item.id).toSet();
        final selectable = catalog
            .where((item) => !registeredIds.contains(item.id))
            .toList(growable: false);

        // 서버가 목록 자체를 안 내려주는 경우와, 목록은 있는데 이미 다 등록한
        // 경우는 사용자에게 다른 뜻이라 문구를 구분한다. 고를 게 없더라도 입력
        // 칸과 버튼은 그대로 두고 비활성으로만 보여 준다 — 화면에 안내 문구만
        // 남으면 기능이 빠진 것처럼 보인다.
        final unavailableNotice = catalog.isEmpty
            ? '지금은 등록할 수 있는 자격증 목록이 없어요.'
            : selectable.isEmpty
            ? '등록할 수 있는 자격증을 모두 추가했어요.'
            : null;

        // 방금 등록해서 목록에서 빠진 값이 남아 있으면 드롭다운이 깨지므로,
        // 고를 수 있는 항목에 있을 때만 선택 값으로 넘긴다.
        final selectedValue =
            selectable.any((item) => item.id == _selectedCertificationId)
            ? _selectedCertificationId
            : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<int>(
              initialValue: selectedValue,
              decoration: InputDecoration(
                labelText: '자격증 고르기',
                helperText: unavailableNotice,
              ),
              items: selectable
                  .map(
                    (item) => DropdownMenuItem<int>(
                      value: item.id,
                      child: Text(item.name),
                    ),
                  )
                  .toList(growable: false),
              onChanged: isBusy || selectable.isEmpty
                  ? null
                  : (value) => setState(() => _selectedCertificationId = value),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: isBusy || selectedValue == null ? null : _add,
              child: const Text('추가하기'),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('자격증 목록을 불러오지 못했어요.'),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => ref.invalidate(certificateCatalogProvider),
            child: const Text('다시 시도'),
          ),
        ],
      ),
    );
  }
}
