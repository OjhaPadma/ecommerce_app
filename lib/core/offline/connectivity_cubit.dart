import 'dart:async';

import 'package:ecommerce_app/core/network/network_info.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ConnectivityCubit extends Cubit<bool> {
  ConnectivityCubit(this._networkInfo) : super(true) {
    _networkInfo.isConnected.then(emit);
    _subscription = _networkInfo.onStatusChange.listen(emit);
  }

  final NetworkInfo _networkInfo;
  StreamSubscription<bool>? _subscription;

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
