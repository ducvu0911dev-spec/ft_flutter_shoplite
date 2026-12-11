import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/features/products/presentation/bloc/view_mode_cubit.dart';

void main() {
  test('defaults to list and toggles between grid and list', () async {
    final cubit = ViewModeCubit();
    addTearDown(cubit.close);

    expect(cubit.state, ViewMode.list);
    final modes = expectLater(
      cubit.stream,
      emitsInOrder([ViewMode.grid, ViewMode.list]),
    );

    cubit.toggle();
    expect(cubit.state, ViewMode.grid);
    cubit.toggle();
    expect(cubit.state, ViewMode.list);
    await modes;
  });
}
