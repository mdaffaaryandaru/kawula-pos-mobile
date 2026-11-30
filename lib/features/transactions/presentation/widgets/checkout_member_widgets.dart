import 'dart:async';

import 'package:flutter/material.dart';

import 'package:kawula_pos/features/members/domain/entities/member.dart';
import 'package:kawula_pos/features/transactions/domain/repositories/checkout_repository.dart';
import 'package:kawula_pos/framework/core/network/network_error_handler.dart';

class CartMemberSelector extends StatefulWidget {
  const CartMemberSelector({
    super.key,
    required this.repository,
    required this.selectedMember,
    required this.onChanged,
    this.preservedMemberId,
    this.preservedMemberName = '',
    this.preservedMemberPhoneNumber = '',
  });

  final CheckoutRepository repository;
  final Member? selectedMember;
  final String? preservedMemberId;
  final String preservedMemberName;
  final String preservedMemberPhoneNumber;
  final ValueChanged<Member?> onChanged;

  @override
  State<CartMemberSelector> createState() => _CartMemberSelectorState();
}

class _CartMemberSelectorState extends State<CartMemberSelector> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  Timer? _searchTimer;
  List<Member> _results = const [];
  bool _isSearching = false;
  bool _isClaimingReward = false;
  String? _searchError;
  int _searchGeneration = 0;

  @override
  void didUpdateWidget(CartMemberSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.selectedMember?.id ?? oldWidget.preservedMemberId) !=
        (widget.selectedMember?.id ?? widget.preservedMemberId)) {
      _searchTimer?.cancel();
      _searchGeneration++;
      _searchController.clear();
      _results = const [];
      _searchError = null;
      _isSearching = false;
    }
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final member = widget.selectedMember;
    final hasPreservedMember =
        member == null && widget.preservedMemberId?.isNotEmpty == true;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Member (opsional)', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              'Pilih member terdaftar atau lanjut sebagai pelanggan umum.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (member != null) ...[
              InputChip(
                avatar: const Icon(Icons.person_outline),
                label: Text('${member.name} · ${member.phoneNumber}'),
                deleteButtonTooltipMessage: 'Hapus member',
                onDeleted: _isClaimingReward ? null : () => _clearSelection(),
              ),
              Text('${member.currentStamps} stamp'),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _isClaimingReward
                    ? null
                    : _claimSelectedMemberReward,
                icon: _isClaimingReward
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.card_giftcard_outlined),
                label: Text(
                  _isClaimingReward ? 'Memproses klaim...' : 'Klaim reward',
                ),
              ),
              Text(
                'Klaim langsung memotong stamp dan terpisah dari transaksi. '
                'Reward perlu diberikan atau diterapkan manual.',
                style: theme.textTheme.bodySmall,
              ),
            ] else if (hasPreservedMember) ...[
              InputChip(
                avatar: const Icon(Icons.person_outline),
                label: Text(
                  '${widget.preservedMemberName.isEmpty ? 'Member Open Bill' : widget.preservedMemberName}'
                  '${widget.preservedMemberPhoneNumber.isEmpty ? '' : ' · ${widget.preservedMemberPhoneNumber}'}',
                ),
                deleteButtonTooltipMessage: 'Hapus member',
                onDeleted: _isClaimingReward ? null : () => _clearSelection(),
              ),
              Text(
                'Member dari Open Bill dipertahankan. Hapus pilihan untuk mencari member lain.',
                style: theme.textTheme.bodySmall,
              ),
            ] else
              TextField(
                key: const ValueKey('cart-member-search'),
                controller: _searchController,
                focusNode: _searchFocusNode,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: 'Cari nama atau nomor telepon',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _isSearching
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: _clearSearch,
                          icon: const Icon(Icons.close),
                        ),
                ),
                onChanged: _onSearchChanged,
              ),
            if (member == null &&
                !hasPreservedMember &&
                _searchController.text.trim().length < 2)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Masukkan minimal 2 karakter untuk mencari.'),
              ),
            if (_searchError case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  error,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            if (_results.isNotEmpty && member == null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _results.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final result = _results[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          child: Icon(Icons.person_outline),
                        ),
                        title: Text(result.name),
                        subtitle: Text(
                          '${result.phoneNumber} · ${result.currentStamps} stamp',
                        ),
                        onTap: () => _selectMember(result),
                      );
                    },
                  ),
                ),
              )
            else if (member == null &&
                !hasPreservedMember &&
                _searchController.text.trim().length >= 2 &&
                !_isSearching &&
                _searchError == null)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Member aktif tidak ditemukan.'),
              ),
          ],
        ),
      ),
    );
  }

  void _selectMember(Member member) {
    _searchTimer?.cancel();
    _searchGeneration++;
    _searchFocusNode.unfocus();
    _searchController.clear();
    setState(() {
      _results = const [];
      _searchError = null;
      _isSearching = false;
    });
    widget.onChanged(member);
  }

  void _clearSelection() {
    _searchTimer?.cancel();
    _searchGeneration++;
    _searchController.clear();
    setState(() {
      _results = const [];
      _searchError = null;
      _isSearching = false;
    });
    widget.onChanged(null);
  }

  void _clearSearch() {
    _searchTimer?.cancel();
    _searchGeneration++;
    _searchController.clear();
    setState(() {
      _results = const [];
      _searchError = null;
      _isSearching = false;
    });
  }

  void _onSearchChanged(String value) {
    _searchTimer?.cancel();
    final query = value.trim();
    final generation = ++_searchGeneration;
    if (widget.selectedMember != null || widget.preservedMemberId != null) {
      widget.onChanged(null);
    }
    setState(() {
      _results = const [];
      _searchError = null;
      _isSearching = query.length >= 2;
    });
    if (query.length < 2) {
      setState(() => _isSearching = false);
      return;
    }
    _searchTimer = Timer(const Duration(milliseconds: 300), () async {
      try {
        final members = await widget.repository.searchMembers(query);
        if (!mounted || generation != _searchGeneration) return;
        setState(() {
          _results = members
              .where((member) => member.isActive)
              .toList(growable: false);
          _isSearching = false;
        });
      } catch (error) {
        if (!mounted || generation != _searchGeneration) return;
        setState(() {
          _isSearching = false;
          _searchError = userFacingErrorMessage(error);
        });
      }
    });
  }

  Future<void> _claimSelectedMemberReward() async {
    final member = widget.selectedMember;
    if (member == null || _isClaimingReward) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Klaim reward member?'),
        content: Text(
          'Klaim untuk ${member.name} akan langsung mengurangi stamp sesuai '
          'program aktif. Klaim ini tidak terhubung ke pembayaran dan reward '
          'harus diberikan atau diterapkan manual.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Klaim sekarang'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isClaimingReward = true);
    try {
      final claim = await widget.repository.claimMemberReward(member.id);
      if (!mounted) return;
      setState(() => _isClaimingReward = false);
      widget.onChanged(claim.member);
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Reward berhasil diklaim'),
          content: Text(
            '${claim.rewardName} (${claim.rewardType}) untuk ${claim.member.name}. '
            'Sisa stamp: ${claim.member.currentStamps}. '
            'Reward belum diterapkan otomatis ke transaksi.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isClaimingReward = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(userFacingErrorMessage(error))));
    }
  }
}
