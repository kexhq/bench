# Starts, greets, and stops: what starting the runtime costs.
import sys

print(f"hello {sys.argv[1] if len(sys.argv) > 1 else 'world'}")
print("bench kernel_ns=0")
