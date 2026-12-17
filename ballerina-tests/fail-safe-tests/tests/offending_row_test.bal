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
