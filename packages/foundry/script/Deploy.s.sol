//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "./DeployHelpers.s.sol";
import { DeployCLAWDReferral } from "./DeployCLAWDReferral.s.sol";
contract DeployScript is ScaffoldETHDeploy {
  function run() external { DeployCLAWDReferral d = new DeployCLAWDReferral(); d.run(); }
}
