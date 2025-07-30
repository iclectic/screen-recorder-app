const path = require("path");
const HtmlWebpackPlugin = require("html-webpack-plugin");

// Renderer process configuration
const rendererConfig = {
  mode: "development",
  target: "electron-renderer",
  entry: {
    main: "./src/renderer/index.tsx",
    toolbar: "./src/renderer/toolbar.tsx"
  },
  output: {
    path: path.resolve(__dirname, "dist"),
    filename: "[name].js",
  },
  resolve: {
    extensions: [".ts", ".tsx", ".js", ".jsx"],
  },
  module: {
    rules: [
      {
        test: /\.(ts|tsx)$/,
        use: "ts-loader",
        exclude: /node_modules/,
      },
      {
        test: /\.css$/i,
        use: ["style-loader", "css-loader"],
      },
    ],
  },
  plugins: [
    new HtmlWebpackPlugin({
      template: "./public/index.html",
      chunks: ['main'],
      filename: 'index.html',
    }),
    new HtmlWebpackPlugin({
      template: "./public/toolbar.html",
      chunks: ['toolbar'],
      filename: 'toolbar.html',
    }),
  ],
  devServer: {
    static: {
      directory: path.join(__dirname, "dist"),
    },
    port: 3000,
    hot: true,
  },
};

// Main process configuration
const mainConfig = {
  mode: "development",
  target: "electron-main",
  entry: "./src/main.ts",
  output: {
    path: path.resolve(__dirname, "dist"),
    filename: "main-process.js",
  },
  resolve: {
    extensions: [".ts", ".js"],
  },
  module: {
    rules: [
      {
        test: /\.ts$/,
        use: "ts-loader",
        exclude: /node_modules/,
      },
    ],
  },
  externals: {
    electron: "commonjs electron",
    keytar: "commonjs keytar",
  },
};

module.exports = [rendererConfig, mainConfig];
