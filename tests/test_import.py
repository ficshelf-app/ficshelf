def test_package_imports():
    import ficfetch
    from ficfetch.main import app
    assert app is not None
