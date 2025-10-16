-- ---------------------------------------------------------------
-- A prototype for generating code for test specifications
-- ---------------------------------------------------------------
-- (C) 04/2025
-- Franz Regensburger (thi_client@fabr.de)
--
-- ---------------------------------------------------------------
-- License: TODO, e.g. Creative Commons
-- ---------------------------------------------------------------
-- In the directory Playgground:
--
-- Start ghci session like this:
--
--  ghci -i../src ../src/GenerateCodeForBash.hs
--
-- or for ghc 9.10
--
--  ghci -Wno-x-partial -i../src ../src/GenerateCodeForBash.hs
--
-- Run code generator like this:
--
--  ghci> :main -f "Specs/sample_simple1.tspec"
--  ghci> :main -f "Specs/sample_simple2.tspec"
--
--  for parse-only:
--  ghci> :main -f "Specs/sample_simple2.tspec" -p
--  ghci> :main -f "Specs/sample_simple2.tspec" -p

{-- FUTURE TODO with decreasing prio:

Prio 1:
  none for the moment

Prio 2:
  none for the moment

Prio 3:
  TODO: add line numbers of source code as comments in the generated scripts

Prio 4:
  TODO: main: compile to file and not to stdout
              then, adapt the Makefile

--}

module Main
where

import Data.List

-- For command line processing in function main
import Control.Exception
import System.Environment

-- Import the parser
import ParseTestSpec

-- --------------------------------------------------------
-- Generate code for the overall bash script (entry point)
-- --------------------------------------------------------

genCodeBash :: Stmt -> IO [String]
genCodeBash ast =
  do
    preamble <- genCodeBashPreamble
    code <- genCodeBashStmt 0 "all" ast
    trailer <- genCodeBashTrailer
    return (preamble ++ code ++ trailer)

-- Generate code for the preamble of the bash script
genCodeBashPreamble :: IO [String]
genCodeBashPreamble =
  return
   ["#!/bin/bash"
   ,""
   ,"# ---------------------------------------------"
   ,"# Helper functions"
   ,"# ---------------------------------------------"
   ,""
   ,"# ---------------------------------------------"
   ,"# Function for running an executable test"
   ,"# ---------------------------------------------"
   ,"# Parameters:"
   ,"# $1: name of the executable test; pathname"
   ,"# $2: prefix for indentation"
   ,"#"
   ,"# The function alters the following global variables:"
   ,"# _test_name: name of the executable file that was executed as a test"
   ,"# _test_res      : result value (last line of output) of the executed test"
   ,"# _test_status   : return code (error code) of the executed test"
   ,"# _out_count     : used to create the prefix for file- and directory names"   
   ,""
   ,"run_test (){"
   ,"    _local_indent=\"$1\""
   ,"    _test_name=\"$2\""
   ,"    shift"
   ,""
   ,"    set -o pipefail"
   ,"    _out_count=$((${_out_count} + 1))"
   ,"    _local_out_count_str=`printf \"%04d\" ${_out_count}`"
   ,"    _local_out_script_name=\"${_out_prefix}/${_local_out_count_str}_test_`basename ${_test_name}`.out\""
   ,""
   ,"    echo -n \"${_local_indent}Running test ${_test_name}\""
   ,"    ${_test_name} \"$@\" > $_local_out_script_name 2>&1"
   ,"    _test_status=$?"
   ,"    _test_res=`tail -1 $_local_out_script_name | sed -e 's/\\r//g'`"
   ,"    set +o pipefail"
   ,""
   ,"    if [ ${_test_status} -ne 0 ]"
   ,"    then echo \"${_local_indent}ERROR: test ${_test_name} returned status code ${_test_status}\""
   ,"         echo \"${_local_indent}ERROR: aborting execution of entire test script!\""
   ,"         exit 1"
   ,"    fi"
   ,"    echo \" produced value \'${_test_res}\' as last line of output\""
   ,""
   ,"    if [ \"${_test_res}\" == \"\" ]"
   ,"    then echo \"${_local_indent}WARNING: test ${_test_name}\""
   ,"         echo \"${_local_indent}WARNING: produced an empty string as output value!\""
   ,"    fi"
   ,"    echo \"\""
   ,"}"
   ,""
   ,"# ---------------------------------------------"
   ,"# Function for running a query"
   ,"# ---------------------------------------------"
   ,"# Parameters:"
   ,"# $1: name of the query; pathname"
   ,"# $2: prefix for indentation"
   ,"#"
   ,"# The function alters the following global variables:"
   ,"# _query_name: name of the executable file that was executed as a query"
   ,"# _query_res       : result value (last line of output) of the executed query"
   ,"# _query_status    : return code (error code) of the executed query"
   ,"# _out_count     : used to create the prefix for file- and directory names"   
   ,""
   ,"run_query (){"
   ,"    _local_indent=\"$1\""
   ,"    _query_name=\"$2\""
   ,"    shift"
   ,""
   ,"    set -o pipefail"
   ,"    _out_count=$((${_out_count} + 1))"
   ,"    _local_out_count_str=`printf \"%04d\" ${_out_count}`"
   ,"    _local_out_script_name=\"${_out_prefix}/${_local_out_count_str}_query_`basename ${_query_name}`.out\""
   ,""
   ,"    echo -n \"${_local_indent}Running query ${_query_name}\""
   ,"    ${_query_name} \"$@\" > $_local_out_script_name 2>&1"
   ,"    _query_status=$?"
   ,"    _query_res=`tail -1 $_local_out_script_name | sed -e 's/\\r//g'`"
   ,"    set +o pipefail"
   ,""
   ,"    if [ ${_query_status} -ne 0 ]"
   ,"    then echo \"${_local_indent}ERROR: query ${_query_name} returned status code ${_query_status}\""
   ,"         echo \"${_local_indent}ERROR: aborting execution of entire test script!\""
   ,"         exit 1"
   ,"    fi"
   -- ,"    echo \" produced value \'${_query_res}\' as last line of output\""
   ,"    echo \" produced value\""
   ,"    echo \"${_local_indent}  \'${_query_res}\'\""
   ,"    echo \"${_local_indent}  as last line of output\""
   ,""
   ,"    if [ \"${_query_res}\" == \"\" ]"
   ,"    then echo \"${_local_indent}WARNING: query ${_query_name}\""
   ,"         echo \"${_local_indent}WARNING: produced an empty string as output value!\""
   ,"    fi"
   ,"    echo \"\""
   ,"}"
   ,""
   ,"# ---------------------------------------------"
   ,"# Function for calling a test script via call  "
   ,"# ---------------------------------------------"
   ,"# Parameters:"
   ,"# $1: name of the test script; pathname"
   ,"# $2: indent level"
   ,"# The function alters the following global variables:"
   ,"# _test_name: name of the executable file that was executed as a test"
   ,"# _test_res      : result value (last line of output) of the executed test"
   ,"# _test_status   : return code (error code) of the executed test"
   ,"# _out_count     : used to create the prefix for file- and directory names"   
   ,""
   ,"run_script (){"
   ,"    _local_indent=\"$1\""
   ,"    _test_name=\"$2\""
   ,""
   ,"    set -o pipefail"
   ,"    _out_count=$((${_out_count} + 1))"
   ,"    _local_out_count_str=`printf \"%04d\" ${_out_count}`"
   ,"    _local_out_dir_name=\"${_out_prefix}/${_local_out_count_str}_script_`basename ${_test_name}`\""
   ,"    _local_out_script_name=\"${_local_out_dir_name}.out\""
   ,""
   ,"    mkdir -p ${_local_out_dir_name}"
   ,""
   ,"    ${_test_name} 0 ${_local_out_dir_name} > $_local_out_script_name 2>&1"
   ,"    _test_status=$?"
   ,"    _test_res=`tail -1 $_local_out_script_name | sed -e 's/\\r//g'`"
   ,"    set +o pipefail"
   ,""
   ,"    if [ ${_test_status} -ne 0 ]"
   ,"    then echo \"${_local_indent}ERROR: test script ${_test_name} returned status code ${_test_status}\""
   ,"         echo \"${_local_indent}ERROR: aborting execution of calling test script!\""
   ,"         exit 1"
   ,"    fi"
   ,"    echo \" produced value \'${_test_res}\' as last line of output\""
   ,""
   ,"    if [ \"${_test_res}\" == \"\" ]"
   ,"    then echo \"${_local_indent}WARNING: test script ${_test_name}\""
   ,"         echo \"${_local_indent}WARNING: produced an empty string as output value!\""
   ,"    fi"
   ,"    echo \"\""
   ,"}"
   ,""
   ,"#-----------------------------------------------"
   ,"#Attributes, which are derived and inherited"
   ,"#-----------------------------------------------"
   ,"_test_name=\"UNDEF\""
   ,"_test_status=\"UNDEF\""
   ,"_test_res=\"UNDEF\""
   ,"_query_name=\"UNDEF\""
   ,"_query_status=\"UNDEF\""
   ,"_query_res=\"UNDEF\""
   ,""
   ,"#-----------------------------------------------"
   ,"# Process command line arguments"
   ,"#-----------------------------------------------"
   ,"if [ $# -ne 2 ]"
   ,"then"
   ,"  echo \"Please provide two parameters to the test script:\""
   ,"  echo \"usage:\""
   ,"  echo \"   scriptname counter prefix\""
   ,"  echo \"e.g.\""
   ,"  echo \"   $0 0 Output\""
   ,"  echo \"FAILED\""
   ,"  exit 1"
   ,"fi"
   ,""
   ,"_out_count=$1"
   ,"_out_prefix=$2"
   ,"mkdir -p ${_out_prefix}"
   ,""
   ,"echo \"-----------------------------------------------\""
   ,"echo \"Executing test script $0\""
--   ,"echo \"PID of shell: $$\""
   ,"echo \"-----------------------------------------------\""
   ,""
   ,""
   ]

-- Generate code for the trailer of the bash script
genCodeBashTrailer =
   return [""
          ,"echo \"-----------------------------------------------\""
--          ,"echo \"PID of shell: $$\""
--          ,"echo \"-----------------------------------------------\""
          ,"echo \"Global attributes at end of script execution:\""
          ,"echo \"_test_name    : $_test_name\""
          ,"echo \"_test_status  : $_test_status\""
          ,"echo \"_test_res     : $_test_res\""
          ,"echo \"_query_name   : $_query_name\""
          ,"echo \"_query_status : $_query_status\""
          ,"echo \"_query_res    : \'$_query_res\'\""

          ,"echo \"-----------------------------------------------\""
          ,"if [ \"$_test_res\" == \"UNDEF\" ]"
          ,"then"
          ,"    echo \"WARNING: vacuous result 'UNDEF' at end of script execution!\""
          ,"fi"
          ,"echo \"$_test_res\""
          ,"exit 0"
          ,""
          ]

-- ----------------------------------------------------
-- Helpers for code generation
-- ----------------------------------------------------

-- Helper for converting lists of code lines to a single string
linesToString :: [String] -> String
linesToString lines = foldl' (++) [] (intersperse "\n" lines)

-- TODO using parameter 'mode' we can unify the code for the helpers
--      genCodeBashAllSeqStmt,genCodeBashMaySeqStmt,genCodeBashAnySeqStmt

-- Helper for AST constructor AllSeq 
genCodeBashAllSeqStmt
  :: Monad m => Int -> String -> [Stmt] -> m [String]

genCodeBashAllSeqStmt ilevel mode [] =
  do let cindent = replicate (ilevel * 4) ' '
     return [cindent ++ "break # dummy loop"]

genCodeBashAllSeqStmt ilevel mode (stmt:stmts) =
  do let cindent = replicate (ilevel * 4) ' '
     codeStmt <- genCodeBashStmt ilevel mode stmt
     let breakAddOn = [cindent ++ "if [ \"${_test_res}\" == \"FAILED\" ]"
                      ,cindent ++ "then echo \"${_indent}STOPPING execution of 'allseq' at level " ++ show ilevel ++ "!\""
                      ,cindent ++ "     break"
                      ,cindent ++ "fi"
                      ,""
                      ]
     codeStmts <- genCodeBashAllSeqStmt ilevel mode stmts
     return (codeStmt ++ breakAddOn ++ codeStmts)

-- Helper for AST constructor MaySeq 
genCodeBashMaySeqStmt
  :: Monad m => Int -> String -> [Stmt] -> m [String]

genCodeBashMaySeqStmt ilevel mode [] =
  do let cindent = replicate (ilevel * 4) ' '
     return [cindent ++ "break # dummy loop"]

genCodeBashMaySeqStmt ilevel mode (stmt:stmts) =
  do let cindent = replicate (ilevel * 4) ' '
     codeStmt <- genCodeBashStmt ilevel mode stmt
     let breakAddOn = [""]
     codeStmts <- genCodeBashMaySeqStmt ilevel mode stmts
     return (codeStmt ++ breakAddOn ++ codeStmts)

-- Helper for AST constructor AnySeq 
genCodeBashAnySeqStmt
  :: Monad m => Int -> String -> [Stmt] -> m [String]

genCodeBashAnySeqStmt ilevel mode [] =
  do let cindent = replicate (ilevel * 4) ' '
     return [cindent ++ "break # dummy loop"]

genCodeBashAnySeqStmt ilevel mode (stmt:stmts) =
  do let cindent = replicate (ilevel * 4) ' '
     codeStmt <- genCodeBashStmt ilevel mode stmt
     let breakAddOn = [cindent ++ "if [ \"${_test_res}\" == \"PASSED\" ]"
                      ,cindent ++ "then echo \"${_indent}STOPPING execution of 'anyseq' at level " ++ show ilevel ++ "!\""
                      ,cindent ++ "     break"
                      ,cindent ++ "fi"
                      ,""
                      ]
     codeStmts <- genCodeBashAnySeqStmt ilevel mode stmts
     return (codeStmt ++ breakAddOn ++ codeStmts)



-- Helper for AST constructors If1 and If2
genCodeBashConditional :: Monad m => Int -> BExpr -> m [String]

genCodeBashConditional ilevel bexpr =
  do let cindent = replicate (ilevel * 4) ' '
     shell_bexp <- translateBexpToShellBexp bexpr
     return [cindent ++ "if [[ " ++ shell_bexp ++ " ]]"]

-- Helper for AST constructors While
genCodeBashWhileConditional ilevel bexpr =
  do let cindent = replicate (ilevel * 4) ' '
     shell_bexp <- translateBexpToShellBexp bexpr
     return [cindent ++ "while [[ " ++ shell_bexp ++ " ]]"]


-- --------------------------------------------------------
-- Generate code for all constructors of statements
-- --------------------------------------------------------

-- TODO using parameter 'mode' we can unify code generation for
--      AST constructors AllSeq, MaySeq and Anyseq using a
--      common command helper function

genCodeBashStmt :: Monad m => Int -> String -> Stmt -> m [String]

-- Generate code for AST constructor AllSeq
genCodeBashStmt ilevel mode (AllSeq ls) =
  do  let cindent = replicate (ilevel * 4) ' ' 
      let header = [cindent ++ "# ---------------------------------------------"
                   ,cindent ++ "# Start 'allseq' at level " ++ show (ilevel+1)
                   ,cindent ++ "# ---------------------------------------------"
                   ,cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
                   ,cindent ++ "echo \"${_indent}Starting execution of statement 'allseq'\""
                   ,cindent ++ "echo \"${_indent}Initializing attribute '_test_res' to value 'UNDEF' on entry of 'allseq'\""
                   ,cindent ++ "_test_res=\"UNDEF\""
                   ,cindent ++ "while true # dummy loop; executes only once"
                   ,cindent ++ "do"
                   --,cindent ++ "    _indent=\"`printf %" ++ show ((ilevel + 1)*4) ++ "s |tr \" \" \" \"`\""
                   ]

      body <- genCodeBashAllSeqStmt (ilevel + 1) "all" ls

      let footer = [cindent ++ "done"
                   ,cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # restore indent"
                   ,cindent ++ "if [ \"$_test_res\" == \"UNDEF\" ]"
                   ,cindent ++ "then"
                   ,cindent ++ "    echo \"${_indent}WARNING: vacuous result 'UNDEF' at end of 'allseq'\""
                   ,cindent ++ "    echo \"${_indent}WARNING: consider to add statement 'pass' or 'fail' at the end\""
                   ,cindent ++ "fi"
                   ,cindent ++ "echo \"${_indent}Finished execution of statement 'allseq' with result \'$_test_res\'\""
                   ,cindent ++ "echo \"${_indent}\""
                   ,cindent ++ "# ---------------------------------------------"
                   ,cindent ++ "# End 'allseq' at level " ++ show (ilevel+1)
                   ,cindent ++ "# ---------------------------------------------"
                   ]

      return (header ++ body ++ footer)


-- Generate code for AST constructor MaySeq
genCodeBashStmt ilevel mode (MaySeq ls) =
  do  let cindent = replicate (ilevel * 4) ' ' 
      let header = [cindent ++ "# ---------------------------------------------"
                   ,cindent ++ "# Start 'mayseq' at level " ++ show (ilevel+1)
                   ,cindent ++ "# ---------------------------------------------"
                   ,cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
                   ,cindent ++ "echo \"${_indent}Starting execution of statement 'mayseq'\""
                   ,cindent ++ "echo \"${_indent}Initializing attribute '_test_res' to value 'UNDEF' on entry of 'mayseq'\""
                   ,cindent ++ "_test_res=\"UNDEF\""
                   ,cindent ++ "while true # dummy loop; executes only once"
                   ,cindent ++ "do"
                   --,cindent ++ "    _indent=\"`printf %" ++ show ((ilevel + 1)*4) ++ "s |tr \" \" \" \"`\""
                   ]

      body <- genCodeBashMaySeqStmt (ilevel + 1) "may" ls

      let footer = [cindent ++ "done"
                   ,cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # restore indent"
                   ,cindent ++ "echo \"${_indent}Setting result value of 'mayseq' to 'PASSED'\""
                   ,cindent ++ "_test_res=\"PASSED\""
                   ,cindent ++ "echo \"${_indent}Finished execution of statement 'mayseq' with result \'$_test_res\'\""
                   ,cindent ++ "echo \"${_indent}\""
                   ,cindent ++ "# ---------------------------------------------"
                   ,cindent ++ "# End 'mayseq' at level " ++ show (ilevel+1)
                   ,cindent ++ "# ---------------------------------------------"
                   ]

      return (header ++ body ++ footer)



-- Generate code for AST constructor AnySeq
genCodeBashStmt ilevel mode (AnySeq ls) =
  do  let cindent = replicate (ilevel * 4) ' ' 
      let header = [cindent ++ "# ---------------------------------------------"
                   ,cindent ++ "# Start 'anyseq' at level " ++ show (ilevel+1)
                   ,cindent ++ "# ---------------------------------------------"
                   ,cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
                   ,cindent ++ "echo \"${_indent}Initializing attribute '_test_res' to value 'UNDEF' on entry of 'anyseq'\""
                   ,cindent ++ "_test_res=\"UNDEF\""
                   ,cindent ++ "echo \"${_indent}Starting execution of statement 'anyseq'\""
                   ,cindent ++ "while true # dummy loop; executes only once"
                   ,cindent ++ "do"
                   --,cindent ++ "    _indent=\"`printf %" ++ show ((ilevel + 1)*4) ++ "s |tr \" \" \" \"`\""
                   ]

      body <- genCodeBashAnySeqStmt (ilevel + 1) "any" ls

      let footer = [cindent ++ "done"
                   ,cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # restore indent"
                   ,cindent ++ "if [ \"$_test_res\" == \"UNDEF\" ]"
                   ,cindent ++ "then"
                   ,cindent ++ "    echo \"${_indent}WARNING: vacuous result 'UNDEF' at end of 'anyseq'\""
                   ,cindent ++ "    echo \"${_indent}WARNING: consider to add statement 'pass' or 'fail' at the end\""
                   ,cindent ++ "fi"
                   ,cindent ++ "echo \"${_indent}Finished execution of statement 'anyseq' with result \'$_test_res\'\""
                   ,cindent ++ "echo \"${_indent}\""
                   ,cindent ++ "# ---------------------------------------------"
                   ,cindent ++ "# End 'anyseq' at level " ++ show (ilevel+1)
                   ,cindent ++ "# ---------------------------------------------"
                   ]

      return (header ++ body ++ footer)


-- Generate code for AST constructor Run
genCodeBashStmt ilevel mode (Run exe params) =
  do let cindent = replicate (ilevel * 4) ' '
     return [
             cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
            ,cindent ++ "run_test " ++ "\"$_indent\" " ++ intercalate " " (map show (exe:params))
            ,cindent ++ "_indent=\"`printf %" ++ show ((ilevel-1)*4) ++ "s |tr \" \" \" \"`\"  # restore indent"
            ]

-- Generate code for AST constructor Call
genCodeBashStmt ilevel mode (Call exe) =
  do let cindent = replicate (ilevel * 4) ' '
     return [
             cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
            ,cindent ++ "echo -n \"${_indent}Calling test script " ++ exe ++ "\""
            ,cindent ++ "run_script " ++ "\"$_indent\" " ++ (show exe)
            ,cindent ++ "_indent=\"`printf %" ++ show ((ilevel-1)*4) ++ "s |tr \" \" \" \"`\"  # restore indent"
            ]

-- Generate code for AST constructor PassAndBreak
genCodeBashStmt ilevel mode (PassAndBreak) =
  do let cindent = replicate (ilevel * 4) ' '
     return [
             cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
            ,cindent ++ "echo \"${_indent}Executing statement 'pass_and_break'\""
            ,cindent ++ "_test_name=\"pass_and_break\";"
                     ++ "_test_status=0;"
                     ++ "_test_res=\"PASSED\""
            ,cindent ++ "break"
            ,cindent ++ "_indent=\"`printf %" ++ show ((ilevel-1)*4) ++ "s |tr \" \" \" \"`\"  # restore indent"
            ]

-- Generate code for AST constructor FailAndBreak
genCodeBashStmt ilevel mode (FailAndBreak) =
  do let cindent = replicate (ilevel * 4) ' '
     return [
             cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
            ,cindent ++ "echo \"${_indent}Executing statement 'fail_and_break'\""
            ,cindent ++ "_test_name=\"fail_and_break\";"
                     ++ "_test_status=0;"
                     ++ "_test_res=\"FAILED\""
            ,cindent ++ "break"
            ,cindent ++ "_indent=\"`printf %" ++ show ((ilevel-1)*4) ++ "s |tr \" \" \" \"`\"  # restore indent"
            ]


-- Generate code for AST constructor Pass
genCodeBashStmt ilevel mode (Pass) =
  do let cindent = replicate (ilevel * 4) ' '
     return [
             cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
            ,cindent ++ "echo \"${_indent}Executing statement 'pass'\""
            ,cindent ++ "_test_name=\"pass\";"
                     ++ "_test_status=0;"
                     ++ "_test_res=\"PASSED\""
            ,cindent ++ "_indent=\"`printf %" ++ show ((ilevel-1)*4) ++ "s |tr \" \" \" \"`\"  # restore indent"
            ]

-- Generate code for AST constructor Fail
genCodeBashStmt ilevel mode (Fail) =
  do let cindent = replicate (ilevel * 4) ' '
     return [
             cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
            ,cindent ++ "echo \"${_indent}Executing statement 'fail'\""
            ,cindent ++ "_test_name=\"fail\";"
                     ++ "_test_status=0;"
                     ++ "_test_res=\"FAILED\""
            ,cindent ++ "_indent=\"`printf %" ++ show ((ilevel-1)*4) ++ "s |tr \" \" \" \"`\"  # restore indent"
            ]

-- Generate code for AST constructor If1
genCodeBashStmt ilevel mode (If1 bexpr stmt) =
  do  let cindent = replicate (ilevel * 4) ' '
      let  header = [ 
                   cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
                   ,cindent ++ "# ---------------------------------------------"
                   ,cindent ++ "# Conditional at level " ++ show (ilevel+1)
                   ,cindent ++ "# ---------------------------------------------"
                   ,cindent ++ "echo \"${_indent}Starting execution of conditional statement with a single branch\""
                   ,cindent ++ "echo \"${_indent}Evaluating conditional\""
                   ]
      conditional <- genCodeBashConditional ilevel bexpr
      branch <- genCodeBashStmt (ilevel + 1) mode stmt
      return (header
               ++ conditional
               ++ [cindent ++ "then"
                  ,cindent ++ "    echo \"${_indent}The conditional evaluated to true\""
                  ]
               ++ branch
               ++ [cindent ++ "fi"
                  ,cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
                  ,cindent ++ "echo \"${_indent}Finished execution of single branch statement 'if' with result \'$_test_res\'\""
                  ,cindent ++ "echo \"${_indent}\""
                  ,cindent ++ "_indent=\"`printf %" ++ show ((ilevel-1)*4) ++ "s |tr \" \" \" \"`\"  # restore indent"
                  ]
             )

-- Generate code for AST constructor If2
genCodeBashStmt ilevel mode (If2 bexpr stmt1 stmt2) =
  do  let cindent = replicate (ilevel * 4) ' '
      let header = [
                   cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
                   ,cindent ++ "# ---------------------------------------------"
                   ,cindent ++ "# Conditional at level " ++ show (ilevel+1)
                   ,cindent ++ "# ---------------------------------------------"
                   ,cindent ++ "echo \"${_indent}Starting execution of conditional statement with two branches\""
                   ,cindent ++ "echo \"${_indent}Evaluating conditional\""
                   ]
      conditional <- genCodeBashConditional ilevel bexpr
      branch1 <- genCodeBashStmt (ilevel + 1) mode stmt1
      branch2 <- genCodeBashStmt (ilevel + 1) mode stmt2
      return (header
               ++ conditional
               ++ [cindent ++ "then"
                  ,cindent ++ "    echo \"${_indent}The conditional evaluated to true\""
                  ]
               ++ branch1
               ++ [cindent ++ "else"
                  ,cindent ++ "    echo \"${_indent}The conditional evaluated to false\""
                  ]
               ++ branch2
               ++ [cindent ++ "fi"
                  ,cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
                  ,cindent ++ "echo \"${_indent}Finished execution of double branch statement 'if' with result \'$_test_res\'\""
                  ,cindent ++ "echo \"${_indent}\""
                  ,cindent ++ "_indent=\"`printf %" ++ show ((ilevel-1)*4) ++ "s |tr \" \" \" \"`\"  # restore indent"
                  ]
             )

-- Generate code for AST constructor While
genCodeBashStmt ilevel mode (While bexpr stmt) =
  do  let cindent = replicate (ilevel * 4) ' '
          header = [cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
                   ,cindent ++ "# ---------------------------------------------"
                   ,cindent ++ "# While loop at level " ++ show (ilevel+1)
                   ,cindent ++ "# ---------------------------------------------"
                   ,cindent ++ "echo \"${_indent}Starting execution of while loop\""
                   ]
      conditional <- genCodeBashWhileConditional ilevel bexpr
      body <- genCodeBashStmt (ilevel + 1) mode stmt
      return (header
               ++ conditional
               ++ [cindent ++ "do"
                  ,cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
                  ,cindent ++ "    echo \"${_indent}The conditional evaluated to true\""
                  ]
               ++ body
               ++ [cindent ++ "done"
                  ,cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
                  ,cindent ++ "echo \"${_indent}Finished execution of statement 'while' with result \'$_test_res\'\""
                  ,cindent ++ "echo \"${_indent}\""
                  ,cindent ++ "_indent=\"`printf %" ++ show ((ilevel-1)*4) ++ "s |tr \" \" \" \"`\"  # restore indent"
                  ]
             )


-- Generate code for AST constructor AssignQueryRes
genCodeBashStmt ilevel mode (AssignQueryRes var exe params) =
  do let cindent = replicate (ilevel * 4) ' '
     return [
            cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
            ,cindent ++ "run_query " ++ "\"$_indent\" " ++ intercalate " " (map show (exe:params))
            ,cindent ++ "echo \"${_indent}Assigning this value to variable '" ++ var ++ "'\""
            ,cindent ++ var ++ "=${_query_res}"
            ,cindent ++ "echo \"${_indent}\""
            ,cindent ++ "_indent=\"`printf %" ++ show ((ilevel-1)*4) ++ "s |tr \" \" \" \"`\"  # restore indent"
            ]

-- Generate code for AST constructor Assign
genCodeBashStmt ilevel mode (Assign var aexpr) =
  do let cindent = replicate (ilevel * 4) ' '
     tr_aexp <- translateAexpToShellAexp aexpr   
     return [
            cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
            ,cindent ++ "echo \"${_indent}Evaluating arithmetic expression\""
            ,cindent ++ var ++ "=$((\"" ++ tr_aexp ++ "\"))"
            ,cindent ++ "echo \"${_indent}Assigned value ${" ++ var ++ "} to variable '" ++ var ++ "'\""
            ,cindent ++ "echo \"${_indent}\""
            ,cindent ++ "_indent=\"`printf %" ++ show ((ilevel-1)*4) ++ "s |tr \" \" \" \"`\"  # restore indent"
            ]

-- Generate code for AST constructor Print
genCodeBashStmt ilevel mode (Print str) =
  do let cindent = replicate (ilevel * 4) ' '
     return [
             cindent ++ "_indent=\"`printf %" ++ show (ilevel*4) ++ "s |tr \" \" \" \"`\"  # set indent"
            ,cindent ++ "echo \"${_indent}\"" ++ show str
            ,cindent ++ "_indent=\"`printf %" ++ show ((ilevel-1)*4) ++ "s |tr \" \" \" \"`\"  # restore indent"
            ]

-- --------------------------------------------------------
-- Generate code for all constructors of expressions
-- --------------------------------------------------------
-- We do it all inside bash

-- Translate boolean expressions
translateBexpToShellBexp :: Monad m => BExpr -> m [Char]

translateBexpToShellBexp (BoolConst True ) = return "(1 -eq 1)"
translateBexpToShellBexp (BoolConst False) = return "(0 -eq 1)"

translateBexpToShellBexp (SEqual (SVar v1) (SVar v2)) =
  return ("($" ++ v1 ++ " == $" ++ v2 ++ " )")
translateBexpToShellBexp (SEqual (SVar v1) (StrConst s2)) =
  return ("($" ++ v1 ++ " == " ++ show s2 ++ ")")

--
-- The next two are no longer possible since changed the grammar
-- such that the left hand side must be a variable.
--
--translateBexpToShellBexp (SEqual (StrConst s1) (SVar v2)) =
--  return ("(" ++ show s1 ++ " == $" ++ v2 ++ ")")
--translateBexpToShellBexp (SEqual (StrConst s1) (StrConst s2)) =
--  return ("(" ++ show s1 ++ " == " ++ show s2 ++ ")")

translateBexpToShellBexp (SMatch (SVar v1) (StrConst s2)) =
  return ("($" ++ v1 ++ " =~ " ++ s2 ++ " )")

translateBexpToShellBexp (SLike (SVar v1) (StrConst s2)) =
  return ("($" ++ v1 ++ " =~ " ++ "^" ++ transLike s2 ++ "$" ++ " )")
    where
      transLike [] = ""
      transLike ('%':'%':ss) = ".*" ++ transLike ss
      transLike (x:ss) = [x] ++ transLike ss

translateBexpToShellBexp (RBinary op e1 e2) =
  do tr_aexp1 <- translateAexpToShellAexp e1
     tr_aexp2 <- translateAexpToShellAexp e2
     let tr_op = (case op of
                   Gthan  -> " > "
                   Lthan  -> " < "
                   Lequal -> " <= "
                   Gequal -> " >= "
                   Equal  -> " == "
                   Nequal -> " != "
                 )
     return ("($((\"" ++ tr_aexp1 ++ tr_op ++ tr_aexp2 ++ "\")) -eq 1)")

translateBexpToShellBexp (Not bexp) =
  do tr_bexp <- translateBexpToShellBexp bexp
     return ("( !" ++ tr_bexp ++ ")")

translateBexpToShellBexp (BBinary op bexp1 bexp2) =
  do tr_bexp1 <- translateBexpToShellBexp bexp1
     tr_bexp2 <- translateBexpToShellBexp bexp2
     let tr_op = (case op of
                   And -> " && "
                   Or  -> " || "
                 )
     return ("(" ++ tr_bexp1 ++ tr_op ++ tr_bexp2 ++ ")")


-- Translate arithmetic expressions
translateAexpToShellAexp :: Monad m => AExpr -> m [Char]

translateAexpToShellAexp (IntConst val) = return (show val)
translateAexpToShellAexp (Var v) = return ("${" ++ v ++ "}") 
translateAexpToShellAexp (Neg aexp) =
  do tr_aexp <- translateAexpToShellAexp aexp
     return ("(-" ++ tr_aexp ++ ")")
translateAexpToShellAexp (ABinary op aexp1 aexp2) =
  do tr_aexp1 <- translateAexpToShellAexp aexp1
     tr_aexp2 <- translateAexpToShellAexp aexp2
     let tr_op = (case op of
                   Multiply -> " * "
                   Divide   -> " / "
                   Add      -> " + "
                   Subtract -> " - "
                 )
     return ("(" ++ tr_aexp1 ++ tr_op ++ tr_aexp2 ++ ")")


-- ----------------------------------------------------
-- Helpers for processing the command line
-- ----------------------------------------------------

process_cmd_line:: [String] -> [(String, String)] -> [(String, String)]
process_cmd_line [] acc = acc

process_cmd_line ("-f" : fn : cs) acc = process_cmd_line cs (("file",fn):acc)
process_cmd_line ("-p" : cs) acc = process_cmd_line cs (("parse_only",""):acc)
process_cmd_line ("-h" : cs) acc = process_cmd_line cs (("help",""):acc)

has_cmdline_key:: [(String, String)] -> String -> Bool
has_cmdline_key acc k = (k `elem` map (\(k,v) -> k) acc)

get_cmdline_key:: [(String, String)] -> String -> String
get_cmdline_key acc k =
  if has_cmdline_key acc k
  then (snd . head) (filter (\(kx,v) -> kx == k) acc)
  else error("ERROR: unable to access key " ++ k ++ " in assoc for command line arguments")


-- ----------------------------------------------------
-- MAIN
-- ----------------------------------------------------

usage :: String
usage = ""
  ++ "\nThis is the code generator for bash code of project cHiLtonik."
  ++ "\n(C) by Franz Regensburger (thi_client@fabr.de), 04/2025"
  ++ "\n"
  ++ "\nThe code generator generates bash code from test specifications."
  ++ "\nThe output of the generator is directed to stdout."
  ++ "\n"
  ++ "\nUsage:"
  ++ "\nGenerateCodeForBash -f filename.spec [-p]"
  ++ "\n"
  ++ "\nIf option '-p' is used, the application only parses the test specification"
  ++ "\ncontaind in the file 'filename.spec' and stops after printing the abstract"
  ++ "\nsyntax tree (AST) of the parsed specification."
  ++ "\n"
  ++ "\nIf option '-p' is not used, the application cross compiles the AST"
  ++ "\ninto a bash script, which is directed to stdout."
  ++ "\n"

main :: IO ()
main = do
  -- process the command line arguments
  cmd_args <- getArgs
  if cmd_args == []
  then putStrLn usage
  else do
    let cmd_args_assoc = process_cmd_line cmd_args []

    let filename = get_cmdline_key cmd_args_assoc "file"
    ast <- parseFileUseStderr filename

    do if has_cmdline_key cmd_args_assoc "parse_only"
       then putStrLn $ show ast
       else
         do code <- genCodeBash ast
            putStrLn $ linesToString code


