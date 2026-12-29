extends TestCase
## Fixtures that MUST fail. `verify_gate.py --self-test` runs this suite and expects exit 1
## with exactly these failures, proving the runner cannot pass a broken test.


func test_failed_assert_is_counted() -> bool:
	assert_eq(1 + 1, 3, "deliberately wrong")
	return true


func test_runtime_error_is_counted() -> bool:
	var missing: Node = null
	missing.get_name()
	return true


func test_runtime_error_after_await_is_counted() -> bool:
	await physics_frames(2)
	var missing: Node = null
	missing.get_name()
	return true


func test_push_error_is_counted() -> bool:
	push_error("deliberate error for the runner self-test")
	return true


func test_passing_control() -> bool:
	assert_true(true, "control")
	return true
