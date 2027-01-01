# Blood 0.0.30 emits a Linux entry shard even for programs without host calls.
# Retain the checked Blood code, introduce just one C ABI entry for the loader.
# Resolve diagnostic names in a separate data-only module. Never link the CRT.
/^define hidden fastcc i8 @blood\$bloody_os_bloody_os\.main\$[a-f0-9]+\(\)/ {
    main = $5
    count++
}
/^attributes #0 = \{/ { sub(/= \{/, "= { noredzone") }
{ print }
END {
    if (count > 1) exit 1
    if (count == 1) {
        print "define void @bloody_os_main() noredzone nounwind {"
        print "  %done = call fastcc i8 " main
        print "  ret void"
        print "}"
    }
}
