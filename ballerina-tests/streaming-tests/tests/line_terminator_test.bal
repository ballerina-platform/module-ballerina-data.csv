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
import ballerina/test;

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyWithStreamInput() returns error? {
    byte[][] chunks = ["first,second\r".toBytes(), "\na,b\nc\r".toBytes(), "\nd,e".toBytes()];
    stream<byte[], error?> input = new (new TestByteStreamIterator(chunks));
    string[][] actual = check csv:parseStream(input, {lineTerminator: csv:CRLF});
    test:assertEquals(actual, [["a", "b\nc"], ["d", "e"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyFailSafeStreamSkipsWholeMalformedRecord() returns error? {
    byte[][] chunks = ["bad,\\q\nfragment,1\r\ngood,2".toBytes()];
    stream<byte[], error?> input = new (new TestByteStreamIterator(chunks));
    csv:ParseOptions options = {header: (), lineTerminator: csv:CRLF, failSafe: {enableConsoleLogs: false}};
    stream<string[], csv:Error?> rows = check csv:parseToStream(input, options);
    string[][] actual = check from string[] row in rows
        select row;
    test:assertEquals(actual, [["good", "2"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyFailSafeStreamKeepsCrLfPairAcrossChunks() returns error? {
    byte[][] chunks = ["bad,\\q\nfragment,1\r".toBytes(), "\ngood,2".toBytes()];
    stream<byte[], error?> input = new (new TestByteStreamIterator(chunks));
    csv:ParseOptions options = {header: (), lineTerminator: csv:CRLF, failSafe: {enableConsoleLogs: false}};
    stream<string[], csv:Error?> rows = check csv:parseToStream(input, options);
    string[][] actual = check from string[] row in rows
        select row;
    test:assertEquals(actual, [["good", "2"]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyWithStreamOutput() returns error? {
    byte[][] chunks = ["first,second\r".toBytes(), "\na,b\nc\r".toBytes(), "\nd,e".toBytes()];
    stream<byte[], error?> input = new (new TestByteStreamIterator(chunks));
    stream<string[], csv:Error?> rows = check csv:parseToStream(input, {lineTerminator: csv:CRLF});
    string[][] actual = check from string[] row in rows
        select row;
    test:assertEquals(actual, [["a", "b\nc"], ["d", "e"]]);
}

// The parser reads 1024 characters at a time, so this puts a CR at the end of one read and its LF in the next.
function repeatChar(string char, int count) returns string {
    string result = "";
    foreach int i in 0 ..< count {
        result += char;
    }
    return result;
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyFailSafeStreamKeepsRowAfterFailureOnSplitLineFeed() returns error? {
    string input = repeatChar("a", 1023) + "\r\n42\r\n43\r\n";
    stream<byte[], error?> byteStream = new (new TestByteStreamIterator([input.toBytes()]));
    csv:ParseOptions options = {header: (), lineTerminator: csv:CRLF, failSafe: {enableConsoleLogs: false}};
    stream<int[], csv:Error?> rows = check csv:parseToStream(byteStream, options);
    int[][] actual = check from int[] row in rows
        select row;
    test:assertEquals(actual, [[42], [43]]);
}

@test:Config {groups: ["line-terminator"]}
function testCrLfOnlyFailSafeStreamSkipsRecordAcrossReads() returns error? {
    string input = "bad,\\q\n" + repeatChar("x", 1016) + "\r\ngood,2";
    stream<byte[], error?> byteStream = new (new TestByteStreamIterator([input.toBytes()]));
    csv:ParseOptions options = {header: (), lineTerminator: csv:CRLF, failSafe: {enableConsoleLogs: false}};
    stream<string[], csv:Error?> rows = check csv:parseToStream(byteStream, options);
    string[][] actual = check from string[] row in rows
        select row;
    test:assertEquals(actual, [["good", "2"]]);
}
