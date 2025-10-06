const SupplyChain = artifacts.require("SupplyChain");

contract("SupplyChain", (accounts) => {
  const [admin, supplier, manufacturer, distributor, retailer, outsider] = accounts;

  let supplyChain;

  before(async () => {
    supplyChain = await SupplyChain.new(admin);
  });

  it("should deploy successfully", async () => {
    assert.ok(supplyChain.address);
  });

  it("should grant and revoke roles", async () => {
    await supplyChain.grantRole(supplier, "supplier", { from: admin });
    const isSupplier = await supplyChain.isSupplier(supplier);
    assert.equal(isSupplier, true, "Supplier role not granted");

    await supplyChain.revokeRole(supplier, "supplier", { from: admin });
    const isSupplierAfter = await supplyChain.isSupplier(supplier);
    assert.equal(isSupplierAfter, false, "Supplier role not revoked");
  });

  it("should allow supplier to create a product", async () => {
    await supplyChain.grantRole(supplier, "supplier", { from: admin });
    const tx = await supplyChain.createProduct("Test Product", "QmHash123", { from: supplier });

    const productId = tx.logs[0].args.productId.toNumber();
    const product = await supplyChain.products(productId);

    assert.equal(product.name, "Test Product", "Product name mismatch");
    assert.equal(product.currentOwner, supplier, "Owner should be supplier");
  });

  it("should transfer ownership", async () => {
    const tx = await supplyChain.createProduct("Product 2", "QmHash456", { from: supplier });
    const productId = tx.logs[0].args.productId.toNumber();

    await supplyChain.transferOwnership(productId, distributor, { from: supplier });

    const product = await supplyChain.products(productId);
    assert.equal(product.currentOwner, distributor, "Ownership not transferred");
  });

  it("should restrict unauthorized IPFS update", async () => {
    const tx = await supplyChain.createProduct("Product 3", "QmHash789", { from: supplier });
    const productId = tx.logs[0].args.productId.toNumber();

    try {
      await supplyChain.updateIpfsHash(productId, "NewHash", { from: outsider });
      assert.fail("Outsider should not update IPFS");
    } catch (err) {
      assert.include(err.message, "Not authorized", "Expected authorization error");
    }
  });

  it("should grant and revoke access to encrypted keys", async () => {
    const tx = await supplyChain.createProduct("Product 4", "QmHashABC", { from: supplier });
    const productId = tx.logs[0].args.productId.toNumber();

    await supplyChain.grantAccess(productId, retailer, "0x1234", { from: supplier });
    const hasAccess = await supplyChain.hasAccess(productId, retailer);
    assert.equal(hasAccess, true, "Retailer should have access");

    await supplyChain.revokeAccess(productId, retailer, { from: supplier });
    const hasAccessAfter = await supplyChain.hasAccess(productId, retailer);
    assert.equal(hasAccessAfter, false, "Retailer access should be revoked");
  });
});
