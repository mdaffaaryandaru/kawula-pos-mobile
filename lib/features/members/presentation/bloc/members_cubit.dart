// Package imports:
import 'package:flutter_bloc/flutter_bloc.dart';
// Project imports:
import 'package:kawula_pos/features/members/domain/repositories/members_repository.dart';
import 'package:kawula_pos/features/members/presentation/bloc/members_state.dart';
import 'package:kawula_pos/features/membership_programs/domain/repositories/membership_programs_repository.dart';
import 'package:kawula_pos/framework/core/network/network_error_handler.dart';

class MembersCubit extends Cubit<MembersState> {
  MembersCubit(this._repository, this._membershipProgramsRepository)
    : super(const MembersLoading());

  final MembersRepository _repository;
  final MembershipProgramsRepository _membershipProgramsRepository;

  Future<void> load() async {
    emit(const MembersLoading());
    try {
      final members = await _repository.getMembers();
      final program = await _membershipProgramsRepository.getCurrentProgram();
      emit(MembersLoaded(members: members, program: program));
    } catch (error) {
      emit(MembersFailure(_messageFor(error)));
    }
  }

  Future<bool> createMember({
    required String name,
    required String phoneNumber,
    required String email,
  }) async {
    try {
      await _repository.createMember(
        name: name,
        phoneNumber: phoneNumber,
        email: email,
      );
      await load();
      return state is MembersLoaded;
    } catch (error) {
      _emitOperationError(error);
      return false;
    }
  }

  Future<bool> updateMember({
    required String memberId,
    required String name,
    required String phoneNumber,
    required String email,
    required bool isActive,
  }) async {
    try {
      await _repository.updateMember(
        memberId: memberId,
        name: name,
        phoneNumber: phoneNumber,
        email: email,
        isActive: isActive,
      );
      await load();
      return state is MembersLoaded;
    } catch (error) {
      _emitOperationError(error);
      return false;
    }
  }

  Future<bool> deleteMember(String memberId) async {
    try {
      await _repository.deleteMember(memberId);
      await load();
      return state is MembersLoaded;
    } catch (error) {
      _emitOperationError(error);
      return false;
    }
  }

  void _emitOperationError(Object error) {
    final currentState = state;
    if (currentState is MembersLoaded) {
      emit(
        MembersLoaded(
          members: currentState.members,
          program: currentState.program,
          errorMessage: _messageFor(error),
        ),
      );
    } else {
      emit(MembersFailure(_messageFor(error)));
    }
  }

  String _messageFor(Object error) {
    return userFacingErrorMessage(error);
  }
}
