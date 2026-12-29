// Copyright (c) 2026, WSO2 LLC. (https://www.wso2.com).
//
// WSO2 LLC. licenses this file to you under the Apache License,
// Version 2.0 (the "License"); you may not use this file except
// in compliance with the License.
// You may obtain a copy of the License at
//
// http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing,
// software distributed under the License is distributed on an
// "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
// KIND, either express or implied. See the License for the
// specific language governing permissions and limitations
// under the License.

import ballerina/data.csv;
import ballerina/file;
import ballerina/io;
import ballerina/test;

type CountedRow record {|
    int a;
    string b;
|};

@test:Config {groups: ["fail_safe"]}
function testOffendingRowPastFirstReadIsLogged() returns error? {
    string directory = check file:createTempDir(prefix = "csv-offending-", dir = "target");
    string logPath = check file:joinPath(directory, "errors.log");
    string input = "a,b\n";
    foreach int i in 0 ..< 300 {
        input += "1,x\n";
    }
    input += "bad,y\n301,z\n302,w";
    CountedRow[] rows = check csv:parseString(input, {
        failSafe: {
            enableConsoleLogs: false,
            fileOutputMode: {filePath: logPath, contentType: csv:RAW_AND_METADATA}
        }
    });
    string content = check io:fileReadString(logPath);
    check file:remove(directory, file:RECURSIVE);
    test:assertEquals(rows.length(), 302);
    test:assertEquals(rows[301], {a: 302, b: "w"});
    test:assertTrue(content.includes("\"offendingRow\":\"bad,y\""), content);
}

type NamedCount record {|
    string a;
    int b;
|};

@test:Config {groups: ["fail_safe"]}
function testOffendingLastRowWithoutTerminatorIsLogged() returns error? {
    // The last value ends at the end of the input, so its conversion fails there.
    check assertLastRowIsLogged("x", csv:LF);
}

@test:Config {groups: ["fail_safe"]}
function testOffendingLastRowAfterCrLfSplitAcrossReadsIsLogged() returns error? {
    // The CR is the last of the first 1024 characters, and its LF starts the next read.
    string name = "";
    foreach int i in 0 ..< 1016 {
        name += "x";
    }
    check assertLastRowIsLogged(name, csv:CRLF);
}

@test:Config {groups: ["fail_safe"]}
function testRejectedLastRowIsNotReturned() returns error? {
    // The values read before the failure must not come back as a row at the end of the input.
    foreach string ending in ["", "\n", "\n\n"] {
        string[][]|csv:Error lists = csv:parseString("x,1\ny,\\q" + ending,
                {header: (), failSafe: {enableConsoleLogs: false}});
        test:assertEquals(lists, [["x", "1"]]);
        NamedCount[]|csv:Error records = csv:parseString("a,b\nx,1\ny,bad" + ending,
                {failSafe: {enableConsoleLogs: false}});
        test:assertEquals(records, [{a: "x", b: 1}]);
    }
}

function assertLastRowIsLogged(string name, csv:LineTerminator lineTerminator) returns error? {
    string terminator = lineTerminator == csv:CRLF ? "\r\n" : "\n";
    string directory = check file:createTempDir(prefix = "csv-offending-", dir = "target");
    string logPath = check file:joinPath(directory, "errors.log");
    NamedCount[] rows = check csv:parseString(string:'join(terminator, "a,b", name + ",1", "y,bad"), {
        lineTerminator,
        failSafe: {
            enableConsoleLogs: false,
            fileOutputMode: {filePath: logPath, contentType: csv:RAW_AND_METADATA}
        }
    });
    string content = check io:fileReadString(logPath);
    check file:remove(directory, file:RECURSIVE);
    test:assertEquals(rows, [{a: name, b: 1}]);
    test:assertTrue(content.includes("\"offendingRow\":\"y,bad\""), content);
}

function streamAndReadLog(string input, csv:LineTerminator lineTerminator) returns [string[][], string]|error {
    string directory = check file:createTempDir(prefix = "csv-offending-", dir = "target");
    string logPath = check file:joinPath(directory, "errors.log");
    string inputPath = check file:joinPath(directory, "input.csv");
    check io:fileWriteString(inputPath, input);
    stream<byte[], io:Error?> byteStream = check io:fileReadBlocksAsStream(inputPath);
    stream<string[], csv:Error?> rows = check csv:parseToStream(byteStream, {
    header: (),
    lineTerminator,
    failSafe: {
        enableConsoleLogs: false,
        fileOutputMode: {filePath: logPath, contentType: csv:RAW_AND_METADATA}
    }
});
    string[][] actual = check from string[] row in rows
        select row;
    string content = check io:fileReadString(logPath);
    check file:remove(directory, file:RECURSIVE);
    return [actual, content];
}

@test:Config {groups: ["fail_safe"]}
function testStreamLogsRejectedRowWhenCrLfIsSplitAcrossReads() returns error? {
    // The parser reads 1024 characters at a time, so the CR ends the first read and its LF starts the next.
    string filler = "";
    foreach int i in 0 ..< 1017 {
        filler += "x";
    }
    [string[][], string] [rows, content] = check streamAndReadLog("bad,\\q" + filler + "\r\nok,2", csv:CRLF);
    test:assertEquals(rows, [["ok", "2"]]);
    test:assertTrue(content.includes("\"offendingRow\":\"bad,"), content);
    test:assertFalse(content.includes("ok,2"), content);
}

@test:Config {groups: ["fail_safe"]}
function testStreamLogsRejectedRowPastFirstRead() returns error? {
    string input = "";
    foreach int i in 0 ..< 300 {
        input += "1,x\n";
    }
    input += "bad,\\q\n301,z";
    [string[][], string] [rows, content] = check streamAndReadLog(input, csv:LF);
    test:assertEquals(rows.length(), 301);
    test:assertTrue(content.includes("\"offendingRow\":\"bad,\\q\""), content);
}
