const SupplyChain = artifacts.require("SupplyChain");

module.exports = function (deployer, network, accounts) {
  // Deploy using the first account in Ganache
  deployer.deploy(SupplyChain, accounts[0]);
};
