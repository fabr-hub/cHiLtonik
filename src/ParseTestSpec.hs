-- ---------------------------------------------------------------
-- A prototype for parsing test specifications
-- ---------------------------------------------------------------
-- This code is based on an example living in the parsec universe.
--   https://wiki.haskell.org/Parsing_a_simple_imperative_language
--
-- (C) 04/2025 for this prototype:
-- Franz Regensburger (thi_client@fabr.de)
--
-- ---------------------------------------------------------------
-- License: TODO, e.g. Creative Commons
-- ---------------------------------------------------------------
-- In the directory Playground:
--
-- Start ghci session like this:
--
--  ghci ../src/ParseTestSpec.hs
--
-- or for ghc 9.10
--
--  ghci -Wno-x-partial ../src/ParseTestSpec.hs
--
-- Run parser like this:
--
--  ghci> parseFile "Specs/sample_simple1.tspec"
--  ghci> parseFile "Specs/sample_simple2.tspec"
--

{-- FUTURE TODO with decreasing prio:

Prio 1:
    none for the moment

Prio 2: add more statements to the language

    TODO: add 'repeatStmt stmt until bExpression': 

    TODO: add finite repetition 'repeat n stmt'

    TODO: add a 'sleep secs' for sleeping for some seconds

Prio 3:
    TODO: add line numbers of source code into the AST
          such that these can be added to bash code during
          later code generation

Prio 4: add command for reading input (not shure about that)

    TODO: add a 'i := read input' for waiting for user input (a string)

--}

module ParseTestSpec (
         BExpr(..), STerm(..), BBinOp(..), RBinOp(..),
         AExpr(..),ABinOp(..), Stmt(..),
         parseFile, parseFileUseStderr)
where

import System.IO
import Control.Monad
import Text.ParserCombinators.Parsec
import Text.ParserCombinators.Parsec.Expr
import Text.ParserCombinators.Parsec.Language
import qualified Text.ParserCombinators.Parsec.Token as Token
import qualified Text.Parsec.Error as Error

-- ---------------------------
-- Data stuctures for the AST
-- ---------------------------

-- Binary expressions
data BExpr = BoolConst Bool
           | Not BExpr
           | SEqual STerm STerm
           | SMatch STerm STerm
           | SLike STerm STerm
           | BBinary BBinOp BExpr BExpr
           | RBinary RBinOp AExpr AExpr
             deriving (Show, Eq)

-- Type for String terms
data STerm = SVar String
           | StrConst String
             deriving (Show, Eq)

-- Binary booloan operators: 
data BBinOp = And | Or deriving (Show, Eq)

-- Relational operators: 
data RBinOp = Gthan | Lthan | Gequal | Lequal | Equal | Nequal deriving (Show, Eq)

-- Now we define the types for arithmetic expressions:
data AExpr = Var String
           | IntConst Integer
           | Neg AExpr
           | ABinary ABinOp AExpr AExpr
             deriving (Show, Eq)

-- And arithmetic operators:
data ABinOp = Add
            | Subtract
            | Multiply
            | Divide
              deriving (Show, Eq)

-- Finally let's take care of the statements:
data Stmt = AllSeq [Stmt]
          | MaySeq [Stmt]
          | AnySeq [Stmt]
          | If1 BExpr Stmt
          | If2 BExpr Stmt Stmt
          | While BExpr Stmt
          | FailAndBreak
          | PassAndBreak
          | Pass
          | Fail
          | Assign String AExpr
          | AssignQueryRes String String [String]
          | Run String [String]
          | Call String
          | Print String
            --deriving (Show, Eq)
            deriving (Eq)

-- ------------------
-- Lexer
-- ------------------
-- Having all the data structures we can go on with writing the code to do
-- actual parsing. First of all we create the language definition using
-- Haskell's record syntax and the constructor emptyDef from
-- Text.ParserCombinators.Parsec.Language:


languageDef =
  emptyDef { Token.commentStart    = "/*"
           , Token.commentEnd      = "*/"
           , Token.commentLine     = "//"
           , Token.identStart      = letter
           , Token.identLetter     = alphaNum <|> char '_'
           , Token.reservedNames   = [ "if"
                                     , "then"
                                     , "else"
                                     , "while"

                                     , "allseq"
                                     , "mayseq"
                                     , "anyseq"
                                     , "end"

                                     , "fail_and_break"
                                     , "pass_and_break"
                                     , "fail"
                                     , "pass"

                                     , "query"
                                     , "run"
                                     , "call"

                                     , "print"
                                     , "equals"
                                     , "is"
                                     , "like"
                                     , "matches"

                                     , "true"
                                     , "false"
                                     , "not"
                                     , "and"
                                     , "or"
                                     ]
           , Token.reservedOpNames = ["+", "-", "*", "/", ":="
                                     , "<", ">", "<=", ">=", "==", "/="
                                     , "and", "or", "not"
                                     ]
           }

-- This creates a language definition that accepts the C-style comments,
-- requires that the identifiers start with a letter, and end with alphanumeric
-- characters plus '_'.
-- Moreover there is a number of reserved names, that cannot be used by the identifiers.

-- Having the above definition we can create a lexer:
lexer = Token.makeTokenParser languageDef

-- lexer contains a number of lexical parsers, that we can use to parse
-- identifiers, reserved words/operations, etc.
-- Now we can select/extract them in the following way: 

identifier = Token.identifier lexer -- parses an identifier
reserved   = Token.reserved   lexer -- parses a reserved name
reservedOp = Token.reservedOp lexer -- parses an operator
parens     = Token.parens     lexer -- parses surrounding parenthesis:
                                    --   parens p
                                    -- takes care of the parenthesis and
                                    -- uses p to parse what's inside them
integer    = Token.integer    lexer -- parses an integer
semi       = Token.semi       lexer -- parses a semicolon
whiteSpace = Token.whiteSpace lexer -- parses whitespace
stringLiteral = Token.stringLiteral lexer -- parses Haskell Strings

-- This isn't really necessary, but should make the code much more readable
-- (also this is the reason why we used the qualified import of
-- Text.ParserCombinators.Parsec.Token). Now we can use them to parse the
-- source code at the token level. One of the nice features of these parsers is
-- that they take care of all whitespace after the tokens. 

-- ------------------
-- Parser
-- ------------------
-- As already mentioned a program in this language is simply a statement, so
-- the main parser should basically only parse a statement. But remember to
-- take care of initial whitespace - our parsers only get rid of whitespace
-- after the tokens!
--

-- Main parser for the test specification language

testSpecParser :: Parser Stmt
testSpecParser =
  do
    whiteSpace
    stmt <- statement
    -- force eof after whitespace following the statement
    -- See https://stackoverflow.com/questions/16209278/parsec-consume-all-input
    eof
    return stmt

-- Statements
statement :: Parser Stmt
statement =   ifStmt
          <|> whileStmt
          <|> fbStmt
          <|> pbStmt
          <|> passStmt
          <|> failStmt
          <|> assignStmt
          <|> allStmt
          <|> mayStmt
          <|> anyStmt
          <|> runStmt
          <|> callStmt
          <|> printStmt

ifStmt :: Parser Stmt
ifStmt =
  do reserved "if"
     cond  <- bExpression
     optional (reserved "then")
     stmt1 <- statement
     do {  reserved "else";
           stmt2 <- statement;
           return (If2 cond stmt1 stmt2) }
       <|> return (If1 cond stmt1)

whileStmt :: Parser Stmt
whileStmt =
  do reserved "while"
     cond <- bExpression
     stmt <- statement
     return $ While cond stmt

assignStmt :: Parser Stmt
assignStmt =
  do var  <- identifier
     reservedOp ":="
     try $ do reserved "query"
              exefile <- stringLiteral
              params <- many stringLiteral
              semi
              return $ AssignQueryRes var exefile params
       <|> do expr <- aExpression
              semi
              return $ Assign var expr

fbStmt :: Parser Stmt
fbStmt = do reserved "fail_and_break"
            semi
            return FailAndBreak

pbStmt :: Parser Stmt
pbStmt = do reserved "pass_and_break"
            semi
            return PassAndBreak

passStmt :: Parser Stmt
passStmt = do reserved "pass"
              semi
              return Pass

failStmt :: Parser Stmt
failStmt = do reserved "fail"
              semi
              return Fail

allStmt :: Parser Stmt
allStmt =
  do reserved "allseq"
     list <- listOfStmts
     reserved "end"
     -- return $ if length list == 1 then head list else AllSeq list
     -- We like to keep the constructor AllSeq)
     return $ AllSeq list

mayStmt :: Parser Stmt
mayStmt =
  do reserved "mayseq"
     list <- listOfStmts
     reserved "end"
     -- return $ if length list == 1 then head list else MaySeq list
     -- We like to keep the constructor MaySeq)
     return $ MaySeq list

anyStmt :: Parser Stmt
anyStmt =
  do reserved "anyseq"
     list <- listOfStmts
     reserved "end"
     -- return $ if length list == 1 then head list else AnySeq list
     -- We like to keep the constructor AnySeq)
     return $ AnySeq list

listOfStmts :: Parser [Stmt]
listOfStmts = 
  do s <- statement
     do { ss <- listOfStmts; return (s : ss) }
       <|> return [s]


runStmt :: Parser Stmt
runStmt =
  do reserved "run"
     exefile <- stringLiteral
     params <- many stringLiteral
     semi
     return $ Run exefile params


callStmt :: Parser Stmt
callStmt =
  do reserved "call"
     exefile <- stringLiteral
     semi
     return $ Call exefile

printStmt :: Parser Stmt
printStmt =
  do reserved "print"
     str <- stringLiteral
     semi
     return $ Print str

-- Expressions
-- What's left is to parse the expressions. Fortunately Parsec provides a very
-- easy way to do that. Let's define the arithmetic and boolean expressions:

aExpression :: Parser AExpr
aExpression = buildExpressionParser aOperators aTerm

bExpression :: Parser BExpr
bExpression = buildExpressionParser bOperators bTerm

-- Now we have to define the lists with operator precedence, associativity and
-- what constructors to use in each case. 

aOperators =
  [ [Prefix (reservedOp "-"   >> return (Neg             ))          ]
  , [Infix  (reservedOp "*"   >> return (ABinary Multiply)) AssocLeft,
     Infix  (reservedOp "/"   >> return (ABinary Divide  )) AssocLeft]
  , [Infix  (reservedOp "+"   >> return (ABinary Add     )) AssocLeft,
     Infix  (reservedOp "-"   >> return (ABinary Subtract)) AssocLeft]
  ]

bOperators =
  [ [Prefix (reservedOp "not" >> return (Not             ))          ]
  , [Infix  (reservedOp "and" >> return (BBinary And     )) AssocRight]
  , [Infix  (reservedOp "or"  >> return (BBinary Or      )) AssocRight]
  ]

-- In case of Prefix operators it is enough to specify which one should be
-- parsed and what is the associated data constructor. Infix operators are
-- defined similarly, but it's necessary to add information about
-- associativity. Note that the operator precedence depends only on the order
-- of the elements in the list.

-- Finally we have to define the terms. In case of arithmetic expressions, it
-- is quite simple: 

aTerm =  parens aExpression
     <|> liftM Var identifier
     <|> liftM IntConst integer

-- However, the term in a boolean expression is a bit more tricky. In this
-- case, a term can also be an expression with relational operator consisting
-- of arithmetic expressions. 

bTerm =  parens bExpression
     <|> (reserved "true"  >> return (BoolConst True ))
     <|> (reserved "false" >> return (BoolConst False))

     -- Try with high prio the parsers for boolean expressions started by a string variable.
     -- This is for comparing or matching variables (left of operator)
     -- to strings or regular expressions (right of operator).
     <|>  try ( do { s1 <- sVar;
                     -- then
                         do { (reservedOp "equals");
                              s2 <- sTerm;
                              return (SEqual s1 s2);}
                     <|> do { (reservedOp "matches");
                              s2 <- sTerm;
                              return (SMatch s1 s2);}
                     <|> do { (reservedOp "is");
                              (reservedOp "like");
                              s2 <- sTerm;
                              return (SLike s1 s2);} ;
           })

           -- otherwise, parse a normal rExpression
           <|> rExpression

-- Therefore we have to define a parser for relational expressions: 

rExpression =
  do a1 <- aExpression
     op <- relation
     a2 <- aExpression
     return $ RBinary op a1 a2

relation =   (reservedOp ">"  >> return Gthan)
         <|> (reservedOp "<"  >> return Lthan)
         <|> (reservedOp "<=" >> return Lequal)
         <|> (reservedOp ">=" >> return Gequal)
         <|> (reservedOp "==" >> return Equal)
         <|> (reservedOp "/=" >> return Nequal)

-- A special parser for string variables
sVar =  liftM SVar identifier

-- A special parser for string terms
sTerm =  sVar
     <|> liftM StrConst stringLiteral

-- ---------------------------------------------------------------
-- A pretty printer for showing the AST
-- ---------------------------------------------------------------

instance Show Stmt where
  show s = prettyStmt 0 s

cindent ilevel = replicate (ilevel * 4) ' '
--cindent ilevel = replicate (ilevel * 4) '-'
--cindent ilevel = foldl' (++) [] (replicate ilevel "IDNT")

-- A helper for sequences

prettyStmtSeq ilevel c     []  = (cindent ilevel) ++ "]"
prettyStmtSeq ilevel c (s:ss)  =
  (cindent ilevel) ++ [c] ++ (prettyStmt ilevel s) ++ "\n"
    ++ prettyStmtSeq ilevel ',' ss

-- A pretty printer for statements

prettyStmt ilevel (AllSeq ss)      =
  "AllSeq\n" ++ prettyStmtSeq (ilevel +1) '[' ss

prettyStmt ilevel (MaySeq ss)      =
  "MaySeq\n" ++ prettyStmtSeq (ilevel +1) '[' ss

prettyStmt ilevel (AnySeq ss)      =
  "AnySeq\n" ++ prettyStmtSeq (ilevel +1) '[' ss

prettyStmt ilevel (If1 bexp s)     =
--  "If1 (" ++ show bexp ++ ")\n"
  "If1 (" ++ prettyBExpr (ilevel + 1) bexp ++ ")\n"
    ++ (cindent (ilevel +1)) ++ "(" ++ prettyStmt (ilevel +1) s ++ ")"

prettyStmt ilevel (If2 bexp s1 s2) =
--  "If2 (" ++ show bexp ++ ")\n"
  "If2 (" ++ prettyBExpr (ilevel + 1) bexp ++ ")\n"
    ++ (cindent (ilevel +1)) ++ "(" ++ prettyStmt (ilevel +1) s1 ++ ")\n" 
    ++ (cindent (ilevel +1)) ++ "(" ++ prettyStmt (ilevel +1) s2 ++ ")" 

prettyStmt ilevel (While bexp s)   =
  "While (" ++ show bexp ++ ")\n"   
    ++ (cindent (ilevel +1)) ++ "(" ++ prettyStmt (ilevel +1) s ++ ")" 


prettyStmt ilevel (FailAndBreak)   = "FailAndBreak"   
prettyStmt ilevel (PassAndBreak)   = "PassAndBreak"   
prettyStmt ilevel (Pass)           = "Pass"   
prettyStmt ilevel (Fail)           = "Fail"   

prettyStmt ilevel (Assign s aexp)  =
  "Assign " ++ show s ++ "\n"
    ++ (cindent (ilevel +1)) ++ "(" ++ show aexp ++ ")"

prettyStmt ilevel (AssignQueryRes s1 s2 ss) =
  "AssignQueryRes " ++ show s1 ++ "\n"
    ++ (cindent (ilevel +1)) ++ show s2 ++ " " ++ prettyStringList ss

prettyStmt ilevel (Run   s ss)     = "Run "   ++ show s ++ " " ++ prettyStringList ss
prettyStmt ilevel (Call  s)        = "Call "  ++ show s
prettyStmt ilevel (Print s)        = "Print " ++ show s  

prettyStringList [] = ""
prettyStringList (s:ss) = show s ++ " " ++ prettyStringList ss

-- A pretty printer for boolean expressions

prettyBExpr ilevel (BoolConst c) = show c

prettyBExpr ilevel (Not bexp) =
  "Not " ++ "\n"
    ++ (cindent (ilevel +1)) ++ "(" ++ prettyBExpr (ilevel + 1) bexp ++ ")"

prettyBExpr ilevel (SEqual s1 s2) =
  "SEqual " ++ "\n"
  ++ (cindent (ilevel +1)) ++ "(" ++ show s1 ++ ")" ++ "\n"
  ++ (cindent (ilevel +1)) ++ "(" ++ show s2 ++ ")"

prettyBExpr ilevel (SMatch s1 s2) =
  "SMatch " ++ "\n"
  ++ (cindent (ilevel +1)) ++ "(" ++ show s1 ++ ")" ++ "\n"
  ++ (cindent (ilevel +1)) ++ "(" ++ show s2 ++ ")"

prettyBExpr ilevel (SLike s1 s2) =
  "SLike " ++ "\n"
  ++ (cindent (ilevel +1)) ++ "(" ++ show s1 ++ ")" ++ "\n"
  ++ (cindent (ilevel +1)) ++ "(" ++ show s2 ++ ")"

prettyBExpr ilevel (BBinary op b1 b2) =
  "BBinary " ++ show op ++ "\n"
    ++ (cindent (ilevel +1)) ++ "(" ++ prettyBExpr (ilevel +1) b1 ++ ")\n"
    ++ (cindent (ilevel +1)) ++ "(" ++ prettyBExpr (ilevel +1) b2 ++ ")"

prettyBExpr ilevel b@(RBinary op e1 e2) =
  "RBinary " ++ show op ++  "\n"
    ++ (cindent (ilevel +1)) ++ "(" ++ show e1 ++ ")\n"
    ++ (cindent (ilevel +1)) ++ "(" ++ show e2 ++ ")"

{-

ghci> parseFile "Specs/sample_simple4.tspec"  
AllSeq
    [Run "ExecutableTests/AllTests/test4"
    ,If2 (BBinary And
            (Not 
                (RBinary Lequal
                    (ABinary Multiply (IntConst 2) (ABinary Add (IntConst 4) (IntConst 6)))
                    (IntConst 30)))
            (BBinary And
                (True)
                (True)))
        (Run "ExecutableTests/AllTests/test2")
        (Run "ExecutableTests/AllTests/test4")
    ,Run "ExecutableTests/AllTests/test6"
    ]

ghci> parseFile "Specs/sample_nested_blocks_2b.tspec"
AllSeq
    [AssignQueryRes "z"
        "ExecutableTests/Queries/test1_int_res"
    ,If2 (RBinary Gthan
            (Var "z")
            (IntConst 25))
        (Run "ExecutableTests/AllTests/extra_test1")
        (If2 (RBinary Gthan
                (Var "z")
                (IntConst 15))
            (Run "ExecutableTests/AllTests/extra_test2")
            (Assign "y"
                (ABinary Add (IntConst 2) (ABinary Multiply (IntConst 3) (Var "z")))))
    ,Run "ExecutableTests/AllTests/test4"
    ]

-}

-- ---------------------------------------------------------------
-- For module testing of the parser
-- ---------------------------------------------------------------
-- If you want to experiment with the parser inside ghci,
-- these functions might be handy

-- Error messages are reported via stdout
parseFile :: String -> IO Stmt
parseFile filename =
  do program  <- readFile filename
     case parse testSpecParser "" program of
       Left e  -> print e >> fail "parse error"
       Right r -> return r

-- Test like this
-- parseFile "Specs/sample4.tspec

-- Like parseFile but error messages are reported via stderr
parseFileUseStderr :: String -> IO Stmt
parseFileUseStderr filename =
  do program  <- readFile filename
     case parse testSpecParser "" program of
       Left e  -> do hPutStrLn stderr "------------- PARSE ERROR -------------"
                     hPutStrLn stderr (show e)
                     hPutStrLn stderr "---------------------------------------"
                     >> fail ("Parse error in file " ++ filename)
       Right r -> return r

