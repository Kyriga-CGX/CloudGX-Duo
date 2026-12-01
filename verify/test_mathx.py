import mathx

def test_case(name, func, *args, should_raise=False):
    try:
        result = func(*args)
        if should_raise:
            print(f"{name}: FAIL - Expected exception but got {result}")
        else:
            print(f"{name}: OK")
    except Exception as e:
        if should_raise:
            print(f"{name}: OK")
        else:
            print(f"{name}: FAIL - Unexpected exception: {e}")

# Test cases
test_case("Normal division", mathx.safe_div, 10, 2)
test_case("Division by zero", mathx.safe_div, 10, 0, should_raise=True)
test_case("Negative numbers", mathx.safe_div, -10, 2)