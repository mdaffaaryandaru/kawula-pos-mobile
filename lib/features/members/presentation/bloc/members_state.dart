// Project imports:
import 'package:kawula_pos/features/members/domain/entities/member.dart';
import 'package:kawula_pos/features/membership_programs/domain/entities/membership_program.dart';

sealed class MembersState {
  const MembersState();
}

final class MembersLoading extends MembersState {
  const MembersLoading();
}

final class MembersLoaded extends MembersState {
  const MembersLoaded({
    required this.members,
    required this.program,
    this.errorMessage,
  });

  final List<Member> members;
  final MembershipProgram program;
  final String? errorMessage;
}

final class MembersFailure extends MembersState {
  const MembersFailure(this.message);

  final String message;
}
