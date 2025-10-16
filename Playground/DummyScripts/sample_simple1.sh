#!/bin/bash

# ---------------------------------------------
# Helper functions
# ---------------------------------------------

# ---------------------------------------------
# Function for running an executable test
# ---------------------------------------------
# Parameters:
# $1: name of the executable test; pathname
# $2: prefix for indentation
#
# The function alters the following global variables:
# _test_name: name of the executable file that was executed as a test
# _test_res      : result value (last line of output) of the executed test
# _test_status   : return code (error code) of the executed test
# _out_count     : used to create the prefix for file- and directory names

run_test (){
    _local_indent="$1"
    _test_name="$2"
    shift

    set -o pipefail
    _out_count=$((${_out_count} + 1))
    _local_out_count_str=`printf "%04d" ${_out_count}`
    _local_out_script_name="${_out_prefix}/${_local_out_count_str}_test_`basename ${_test_name}`.out"

    echo -n "${_local_indent}Running test ${_test_name}"
    ${_test_name} "$@" > $_local_out_script_name 2>&1
    _test_status=$?
    _test_res=`tail -1 $_local_out_script_name | sed -e 's/\r//g'`
    set +o pipefail

    if [ ${_test_status} -ne 0 ]
    then echo "${_local_indent}ERROR: test ${_test_name} returned status code ${_test_status}"
         echo "${_local_indent}ERROR: aborting execution of entire test script!"
         exit 1
    fi
    echo " produced value '${_test_res}' as last line of output"

    if [ "${_test_res}" == "" ]
    then echo "${_local_indent}WARNING: test ${_test_name}"
         echo "${_local_indent}WARNING: produced an empty string as output value!"
    fi
    echo ""
}

# ---------------------------------------------
# Function for running a query
# ---------------------------------------------
# Parameters:
# $1: name of the query; pathname
# $2: prefix for indentation
#
# The function alters the following global variables:
# _query_name: name of the executable file that was executed as a query
# _query_res       : result value (last line of output) of the executed query
# _query_status    : return code (error code) of the executed query
# _out_count     : used to create the prefix for file- and directory names

run_query (){
    _local_indent="$1"
    _query_name="$2"
    shift

    set -o pipefail
    _out_count=$((${_out_count} + 1))
    _local_out_count_str=`printf "%04d" ${_out_count}`
    _local_out_script_name="${_out_prefix}/${_local_out_count_str}_query_`basename ${_query_name}`.out"

    echo -n "${_local_indent}Running query ${_query_name}"
    ${_query_name} "$@" > $_local_out_script_name 2>&1
    _query_status=$?
    _query_res=`tail -1 $_local_out_script_name | sed -e 's/\r//g'`
    set +o pipefail

    if [ ${_query_status} -ne 0 ]
    then echo "${_local_indent}ERROR: query ${_query_name} returned status code ${_query_status}"
         echo "${_local_indent}ERROR: aborting execution of entire test script!"
         exit 1
    fi
    echo " produced value"
    echo "${_local_indent}  '${_query_res}'"
    echo "${_local_indent}  as last line of output"

    if [ "${_query_res}" == "" ]
    then echo "${_local_indent}WARNING: query ${_query_name}"
         echo "${_local_indent}WARNING: produced an empty string as output value!"
    fi
    echo ""
}

# ---------------------------------------------
# Function for calling a test script via call  
# ---------------------------------------------
# Parameters:
# $1: name of the test script; pathname
# $2: indent level
# The function alters the following global variables:
# _test_name: name of the executable file that was executed as a test
# _test_res      : result value (last line of output) of the executed test
# _test_status   : return code (error code) of the executed test
# _out_count     : used to create the prefix for file- and directory names

run_script (){
    _local_indent="$1"
    _test_name="$2"

    set -o pipefail
    _out_count=$((${_out_count} + 1))
    _local_out_count_str=`printf "%04d" ${_out_count}`
    _local_out_dir_name="${_out_prefix}/${_local_out_count_str}_script_`basename ${_test_name}`"
    _local_out_script_name="${_local_out_dir_name}.out"

    mkdir -p ${_local_out_dir_name}

    ${_test_name} 0 ${_local_out_dir_name} > $_local_out_script_name 2>&1
    _test_status=$?
    _test_res=`tail -1 $_local_out_script_name | sed -e 's/\r//g'`
    set +o pipefail

    if [ ${_test_status} -ne 0 ]
    then echo "${_local_indent}ERROR: test script ${_test_name} returned status code ${_test_status}"
         echo "${_local_indent}ERROR: aborting execution of calling test script!"
         exit 1
    fi
    echo " produced value '${_test_res}' as last line of output"

    if [ "${_test_res}" == "" ]
    then echo "${_local_indent}WARNING: test script ${_test_name}"
         echo "${_local_indent}WARNING: produced an empty string as output value!"
    fi
    echo ""
}

#-----------------------------------------------
#Attributes, which are derived and inherited
#-----------------------------------------------
_test_name="UNDEF"
_test_status="UNDEF"
_test_res="UNDEF"
_query_name="UNDEF"
_query_status="UNDEF"
_query_res="UNDEF"

#-----------------------------------------------
# Process command line arguments
#-----------------------------------------------
if [ $# -ne 2 ]
then
  echo "Please provide two parameters to the test script:"
  echo "usage:"
  echo "   scriptname counter prefix"
  echo "e.g."
  echo "   $0 0 Output"
  echo "FAILED"
  exit 1
fi

_out_count=$1
_out_prefix=$2
mkdir -p ${_out_prefix}

echo "-----------------------------------------------"
echo "Executing test script $0"
echo "-----------------------------------------------"


# ---------------------------------------------
# Start 'allseq' at level 1
# ---------------------------------------------
_indent="`printf %0s |tr " " " "`"  # set indent
echo "${_indent}Starting execution of statement 'allseq'"
echo "${_indent}Initializing attribute '_test_res' to value 'UNDEF' on entry of 'allseq'"
_test_res="UNDEF"
while true # dummy loop; executes only once
do
    _indent="`printf %4s |tr " " " "`"  # set indent
    run_test "$_indent" "ExecutableTests/test4" "Speed=12" "Time1=14"
    _indent="`printf %0s |tr " " " "`"  # restore indent
    if [ "${_test_res}" == "FAILED" ]
    then echo "${_indent}STOPPING execution of 'allseq' at level 1!"
         break
    fi

    _indent="`printf %4s |tr " " " "`"  # set indent
    run_test "$_indent" "ExecutableTests/test5"
    _indent="`printf %0s |tr " " " "`"  # restore indent
    if [ "${_test_res}" == "FAILED" ]
    then echo "${_indent}STOPPING execution of 'allseq' at level 1!"
         break
    fi

    _indent="`printf %4s |tr " " " "`"  # set indent
    run_test "$_indent" "ExecutableTests/test6" "Bla Bums" "Didl" "Dum"
    _indent="`printf %0s |tr " " " "`"  # restore indent
    if [ "${_test_res}" == "FAILED" ]
    then echo "${_indent}STOPPING execution of 'allseq' at level 1!"
         break
    fi

    break # dummy loop
done
_indent="`printf %0s |tr " " " "`"  # restore indent
if [ "$_test_res" == "UNDEF" ]
then
    echo "${_indent}WARNING: vacuous result 'UNDEF' at end of 'allseq'"
    echo "${_indent}WARNING: consider to add statement 'pass' or 'fail' at the end"
fi
echo "${_indent}Finished execution of statement 'allseq' with result '$_test_res'"
echo "${_indent}"
# ---------------------------------------------
# End 'allseq' at level 1
# ---------------------------------------------

echo "-----------------------------------------------"
echo "Global attributes at end of script execution:"
echo "_test_name    : $_test_name"
echo "_test_status  : $_test_status"
echo "_test_res     : $_test_res"
echo "_query_name   : $_query_name"
echo "_query_status : $_query_status"
echo "_query_res    : '$_query_res'"
echo "-----------------------------------------------"
if [ "$_test_res" == "UNDEF" ]
then
    echo "WARNING: vacuous result 'UNDEF' at end of script execution!"
fi
echo "$_test_res"
exit 0

