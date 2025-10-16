#################################################
# Install prerequisites
#################################################

- Haskell; at least 9.4.5, we use 9.10.1

####----
# Check Haskell installation

lars@ss24-LogicMath-2204:~

$ ghc -version
ghc-9.4.5: on the commandline: malformed integer argument in -version
Usage: For basic information, try the `--help' option.

####----
- Install Haskell module parsec
  See file Doc/Installing-Parsec-Library.txt

cabal update

lars@ss24-LogicMath-2204:~

cabal update

cabal install --lib parsec

####----
- Install some additional GNU/Linux tools
    * tree  
    * perl  (perl 5, version 24)
    * bash
        We tested with GNU bash, Version 5.1.16 on a laptop
        and on a Pi 3B+ we tested with GNU bash, Version 4.4.12 

Install/Update

sudo apt-get update

sudo apt-get install tree
# tree is latest version

sudo apt-get install perl
# only updates for perl

sudo apt-get install bash
# only updates for bash


#################################################
# Clone the repo
#################################################

cd $HOME

git clone \
  https://student1:ATBBEk28atbjukhWvPSbZTJqSE2G0855D7EB@bitbucket.org/student1/git_public_chiltonic.git \
  cHiLtonik


#################################################
# Build generator from Haskell source
#################################################

cd ~/cHiLtonik/src

./doBuild.Haskell_older_than_9_10.sh

# Link generator and helper scripts

mkdir -p ~/bin

cd ~/bin

rm -f ./GenerateCodeForBash
rm -f ./runTestScript
rm -f ./genTestStatsFilter
rm -f ./genTestStats

ln -s ../cHiLtonik/src/build/bin/GenerateCodeForBash .
ln -s ../cHiLtonik/src/runTestScript .
ln -s ../cHiLtonik/src/genTestStatsFilter .
ln -s ../cHiLtonik/src/genTestStats .

#################################################
# Generate shell code from test specs in the Playground
#################################################

cd ~/cHiLtonik/Playground

make clean; make

#################################################
# Run a script
#################################################

cd ~/cHiLtonik/Playground

rm -rf Output

runTestScript Scripts/sample_call1.sh Output

#> output
-----------------------------------------------
Executing test script Scripts/sample_call1.sh
-----------------------------------------------
Starting execution of statement 'allseq'
Initializing attribute '_test_res' to value 'UNDEF' on entry of 'allseq'
    Running query ExecutableTests/Queries/identify_SIL_string_res produced value 'M9' as last line of output

    Assigning this value to variable 'model'

    Starting execution of conditional statement with a single branch
    Evaluating conditional
    The conditional evaluated to true
        Starting execution of statement 'allseq'
        Initializing attribute '_test_res' to value 'UNDEF' on entry of 'allseq'
            Running test ExecutableTests/AllTests/m9_test1 produced value 'PASSED' as last line of output

            Running test ExecutableTests/AllTests/m9_test2 produced value 'PASSED' as last line of output

        Finished execution of statement 'allseq' with result 'PASSED'

    Finished execution of single branch statement 'if' with result 'PASSED'

    Calling test script DummyScripts/sample_simple1.sh produced value 'PASSED' as last line of output

    Running test ExecutableTests/AllTests/test5 produced value 'PASSED' as last line of output

Finished execution of statement 'allseq' with result 'PASSED'

-----------------------------------------------
Global attributes at end of script execution:
_test_name    : ExecutableTests/AllTests/test5
_test_status  : 0
_test_res     : PASSED
_query_name   : ExecutableTests/Queries/identify_SIL_string_res
_query_status : 0
_query_res    : M9
-----------------------------------------------
PASSED

# Inspect the tree of generated output files

tree Output

#> output

Output
├── 0000_script_sample_call1.sh
│   ├── 0001_query_identify_SIL_string_res.out
│   ├── 0002_test_m9_test1.out
│   ├── 0003_test_m9_test2.out
│   ├── 0004_script_sample_simple1.sh
│   │   ├── 0001_test_test4.out
│   │   ├── 0002_test_test5.out
│   │   └── 0003_test_test6.out
│   ├── 0004_script_sample_simple1.sh.out
│   └── 0005_test_test5.out
└── 0000_script_sample_call1.sh.out

#################################################
# Create statistics
#################################################

genTestStats Output

#> output

Test statistics:
    1	ExecutableTests/AllTests/m9_test1:PASSED
    1	ExecutableTests/AllTests/m9_test2:PASSED
    1	ExecutableTests/AllTests/test4:PASSED
    2	ExecutableTests/AllTests/test5:PASSED
    1	ExecutableTests/AllTests/test6:PASSED

Script statistics:
    1	DummyScripts/sample_simple1.sh:PASSED


#################################################
# Have fun!
#################################################

