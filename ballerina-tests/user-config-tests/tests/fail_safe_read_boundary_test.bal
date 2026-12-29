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
import ballerina/lang.runtime;
import ballerina/test;

// The parser reads 1024 characters at a time. These inputs make fail-safe recovery reach the end of a read.
// Each parse runs beside a timer, so that a parser that never returns fails the test.

isolated function parseRows(string input, csv:LineTerminator lineTerminator) returns string[][]|csv:Error {
    return csv:parseString(input, {header: (), lineTerminator, failSafe: {enableConsoleLogs: false}});
}

isolated function expire() {
    runtime:sleep(30);
}

function assertRowsBeforeTimeout(string input, csv:LineTerminator lineTerminator, string[][] expected) {
    future<string[][]|csv:Error> parsing = @strand {thread: "any"} start parseRows(input, lineTerminator);
    future<()> timer = @strand {thread: "any"} start expire();
    string[][]|error? actual = wait parsing | timer;
    if actual is () {
        test:assertFail("parseString did not return within 30 seconds");
    }
    test:assertEquals(actual, expected);
}

isolated function filler(int count) returns string {
    string result = "";
    foreach int i in 0 ..< count {
        result += "x";
    }
    return result;
}

@test:Config {groups: ["line-terminator"]}
function testFailSafeRecoveryWithCrLfSplitAcrossReadsReturns() {
    assertRowsBeforeTimeout("\\q\n" + filler(1020) + "\r\nok,2", csv:CRLF, [["ok", "2"]]);
}

@test:Config {groups: ["line-terminator"]}
function testFailSafeRecoveryEndingAtReadEndReturns() {
    assertRowsBeforeTimeout("\\q" + filler(1020) + "\r\nok,2", csv:CRLF, [["ok", "2"]]);
}

@test:Config {groups: ["line-terminator"]}
function testFailSafeRecoveryOfRowLongerThanReadReturns() {
    assertRowsBeforeTimeout("\\q" + filler(1100) + "\nok,2", csv:LF, [["ok", "2"]]);
}

@test:Config {groups: ["line-terminator"]}
function testFailSafeRecoveryOfRowSpanningSeveralReadsReturns() {
    assertRowsBeforeTimeout("\\q" + filler(2500) + "\r\nok,2", csv:CRLF, [["ok", "2"]]);
}

@test:Config {groups: ["line-terminator"]}
function testFailSafeRecoveryOfLastRowEndingAtReadEndReturns() {
    assertRowsBeforeTimeout("\\q" + filler(1020) + "\r\n", csv:CRLF, []);
}

@test:Config {groups: ["line-terminator"]}
function testFailSafeRecoveryOfSecondBadRowAfterFirstReadKeepsFollowingRows() {
    string input = "first,1\r\n\\q\n" + filler(1011) + "\r\nbad,\\q\r\ngood,2\r\ntail,3\r\nlast,4";
    assertRowsBeforeTimeout(input, csv:CRLF, [["first", "1"], ["good", "2"], ["tail", "3"], ["last", "4"]]);
}

@test:Config {groups: ["line-terminator"]}
function testFailSafeRecoveryPastFirstReadKeepsFollowingRows() {
    string input = "";
    string[][] expected = [];
    foreach int i in 0 ..< 300 {
        input += "1,x\n";
        expected.push(["1", "x"]);
    }
    input += "bad,\\q\n301,z\n302,w";
    expected.push(["301", "z"], ["302", "w"]);
    assertRowsBeforeTimeout(input, csv:LF, expected);
}

isolated function parseBadRowAtEveryOffset(int 'start, int end, csv:LineTerminator lineTerminator)
        returns int[]|csv:Error {
    string terminator = lineTerminator == csv:CRLF ? "\r\n" : "\n";
    int[] failedOffsets = [];
    foreach int offset in 'start ... end {
        // The first row fills the input up to the offset, where the bad row starts.
        string first = filler(offset - 2 - terminator.length());
        string input = string:'join(terminator, first + ",1", "bad,\\q", "good,2", "tail,3");
        string[][] rows = check parseRows(input, lineTerminator);
        if rows != [[first, "1"], ["good", "2"], ["tail", "3"]] {
            failedOffsets.push(offset);
        }
    }
    return failedOffsets;
}

@test:Config {groups: ["line-terminator"]}
function testFailSafeRecoveryWithBadRowAtEveryOffsetAroundReadEnd() {
    csv:LineTerminator[] lineTerminators = [csv:LF, csv:CRLF];
    foreach csv:LineTerminator lineTerminator in lineTerminators {
        future<int[]|csv:Error> parsing = @strand {thread: "any"}
                start parseBadRowAtEveryOffset(1000, 1050, lineTerminator);
        future<()> timer = @strand {thread: "any"} start expire();
        int[]|error? failedOffsets = wait parsing | timer;
        if failedOffsets is () {
            test:assertFail("parseString did not return within 30 seconds");
        }
        test:assertEquals(failedOffsets, [], "Wrong rows when the bad row starts at these offsets");
    }
}
