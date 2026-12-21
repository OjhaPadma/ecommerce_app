import 'package:hydrated_bloc/hydrated_bloc.dart';

class LocaleCubit extends HydratedCubit<String> {
  LocaleCubit() : super('en');

  void setLocale(String code) => emit(code);

  @override
  String? fromJson(Map<String, dynamic> json) => json['code'] as String?;

  @override
  Map<String, dynamic>? toJson(String state) => {'code': state};
}
