#!/bin/bash
#
# For a more advanced build mechanism see e.g.
#  https://stackoverflow.com/questions/76986436/makefile-place-o-files-into-a-subfolder

mkdir -p build/obj build/bin

ghc -odir build/obj -hidir build/obj -o build/bin  -c GenerateCodeForBash.hs --make

# ParseTestSpec.o and ParseTestSpec.hi will be compiled automatically

ghc -o build/bin/GenerateCodeForBash  -odir build/obj -hidir build/obj build/obj/Main.o build/obj/ParseTestSpec.o

